#!/usr/bin/env bash
set -euo pipefail

INSTALLER_NAME="install-architect"
INSTALLER_VERSION="1.0.0"

DESTINATION=""
PROTOCOL_ROOT=""
TEMPLATE="architect-core"
VERSION="latest"
MODE="merge"
DRY_RUN=0
LIST_TEMPLATES=0
NO_GIT_ROOT=0
OVERLAYS=()

usage() {
  cat <<'EOF'
Usage: install-architect.sh [options]

Options:
  --destination PATH       Target repository path. Defaults to current Git root or current directory.
  --protocol-root PATH     Architect Protocol repository root. Defaults to this script's parent repo.
  --template ID            Template id. Default: architect-core.
  --version VERSION        Template version. Default: latest.
  --overlay ID             Overlay template id. May be passed multiple times.
  --mode MODE              new, merge, overwrite, or upgrade. Default: merge.
  --dry-run                Print planned changes without writing files.
  --list-templates         List available templates and exit.
  --no-git-root            Do not resolve destination to the current Git root.
  -h, --help               Show this help.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --destination) DESTINATION="${2:-}"; shift 2 ;;
    --protocol-root) PROTOCOL_ROOT="${2:-}"; shift 2 ;;
    --template) TEMPLATE="${2:-}"; shift 2 ;;
    --version) VERSION="${2:-}"; shift 2 ;;
    --overlay) OVERLAYS+=("${2:-}"); shift 2 ;;
    --mode) MODE="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --list-templates) LIST_TEMPLATES=1; shift ;;
    --no-git-root) NO_GIT_ROOT=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

case "$MODE" in
  new|merge|overwrite|upgrade) ;;
  *) echo "Invalid --mode: $MODE" >&2; exit 2 ;;
esac

require_python() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "python3 is required by install-architect.sh for JSON parsing." >&2
    exit 1
  fi
}

abs_path() {
  python3 - "$1" <<'PY'
import os, sys
print(os.path.abspath(sys.argv[1]))
PY
}

script_dir() {
  local src="${BASH_SOURCE[0]}"
  while [[ -L "$src" ]]; do
    local dir
    dir="$(cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd)"
    src="$(readlink "$src")"
    [[ "$src" != /* ]] && src="$dir/$src"
  done
  cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd
}

find_protocol_root() {
  if [[ -n "$PROTOCOL_ROOT" ]]; then
    local root
    root="$(abs_path "$PROTOCOL_ROOT")"
    [[ -d "$root/templates" ]] || { echo "Protocol root does not contain templates/: $root" >&2; exit 1; }
    echo "$root"
    return
  fi

  local sd parent cwd
  sd="$(script_dir)"
  parent="$(abs_path "$sd/..")"
  cwd="$(abs_path ".")"

  for candidate in "$parent" "$sd" "$cwd"; do
    if [[ -d "$candidate/templates" ]]; then
      echo "$candidate"
      return
    fi
  done

  echo "Could not locate the Architect Protocol repository root. Run from the protocol repo, or pass --protocol-root PATH." >&2
  exit 1
}

find_destination_root() {
  local start="$1"
  [[ -n "$start" ]] || start="."
  start="$(abs_path "$start")"

  if [[ "$NO_GIT_ROOT" -eq 0 ]] && command -v git >/dev/null 2>&1; then
    local root
    if root="$(git -C "$start" rev-parse --show-toplevel 2>/dev/null)"; then
      abs_path "$root"
      return
    fi
  fi

  echo "$start"
}

json_escape_array() {
  python3 - "$@" <<'PY'
import json, sys
print(json.dumps(list(sys.argv[1:])))
PY
}

list_templates_json() {
  local root="$1"
  python3 - "$root" <<'PY'
import json, os, re, sys
root = os.path.abspath(sys.argv[1])
templates_dir = os.path.join(root, "templates")
registry_path = os.path.join(templates_dir, "templates.registry.json")
templates = []

def add(item):
    key = (item.get("id"), item.get("version"), item.get("path"))
    for existing in templates:
        if (existing.get("id"), existing.get("version"), existing.get("path")) == key or existing.get("path") == item.get("path"):
            return
    templates.append(item)

if os.path.isfile(registry_path):
    with open(registry_path, "r", encoding="utf-8") as f:
        data = json.load(f)
    for item in data.get("templates", []):
        add(item)

for current, dirs, files in os.walk(templates_dir) if os.path.isdir(templates_dir) else []:
    if "architect.template.json" in files:
        manifest_path = os.path.join(current, "architect.template.json")
        with open(manifest_path, "r", encoding="utf-8") as f:
            manifest = json.load(f)
        rel = os.path.relpath(current, root).replace(os.sep, "/")
        add({
            "id": manifest.get("id", "architect-core"),
            "version": manifest.get("version", "0.0.0"),
            "path": rel,
            "kind": manifest.get("kind", "complete-template"),
            "category": manifest.get("category", "custom"),
            "status": manifest.get("status", "discovered"),
            "default": False,
            "installsAs": manifest.get("installsAs", "architect")
        })

legacy = os.path.join(templates_dir, "architect")
if os.path.isdir(legacy):
    add({
        "id": "architect-core", "version": "legacy", "path": "templates/architect",
        "kind": "complete-template", "category": "core", "status": "legacy",
        "default": len(templates) == 0, "installsAs": "architect"
    })

if os.path.isdir(templates_dir):
    for name in sorted(os.listdir(templates_dir)):
        path = os.path.join(templates_dir, name)
        m = re.match(r"architect-v(.+)$", name)
        if m and os.path.isdir(path):
            version = m.group(1)
            if len(version.split(".")) == 2:
                version = version + ".0"
            add({
                "id": "architect-core", "version": version,
                "path": os.path.relpath(path, root).replace(os.sep, "/"),
                "kind": "complete-template", "category": "core", "status": "transitional",
                "default": len(templates) == 0, "installsAs": "architect"
            })

print(json.dumps(templates))
PY
}

resolve_template_json() {
  local root="$1" template_id="$2" template_version="$3"
  local templates_json
  templates_json="$(list_templates_json "$root")"
  python3 - "$root" "$template_id" "$template_version" "$templates_json" <<'PY'
import json, os, re, sys
root, template_id, template_version, templates_json = sys.argv[1:5]
templates = json.loads(templates_json)

def semver(v):
    if not v:
        return (0,0,0)
    v = str(v).strip()
    if v.startswith("v"):
        v = v[1:]
    if v == "legacy":
        return (-1,0,0)
    nums = []
    for part in v.split(".")[:3]:
        m = re.match(r"(\d+)", part)
        nums.append(int(m.group(1)) if m else 0)
    while len(nums) < 3:
        nums.append(0)
    return tuple(nums)

matches = [t for t in templates if t.get("id") == template_id]
if not matches:
    print(f"Template not found: {template_id}", file=sys.stderr)
    sys.exit(1)
if template_version == "latest":
    stable = [t for t in matches if t.get("status") == "stable" or t.get("default") is True] or matches
    selected = sorted(stable, key=lambda t: semver(t.get("version")), reverse=True)[0]
else:
    normalized = template_version[1:] if template_version.startswith("v") else template_version
    exact = [t for t in matches if str(t.get("version")) == template_version or str(t.get("version")) == normalized]
    if not exact:
        print(f"Template version not found: {template_id}@{template_version}", file=sys.stderr)
        sys.exit(1)
    selected = exact[0]

template_root = os.path.abspath(os.path.join(root, selected["path"]))
manifest_path = os.path.join(template_root, "architect.template.json")
manifest = None
if os.path.isfile(manifest_path):
    with open(manifest_path, "r", encoding="utf-8") as f:
        manifest = json.load(f)

if manifest and manifest.get("sourceRoot"):
    source_root = os.path.abspath(os.path.join(template_root, manifest["sourceRoot"]))
elif os.path.isdir(os.path.join(template_root, "files", "architect")):
    source_root = os.path.join(template_root, "files", "architect")
elif os.path.isdir(os.path.join(template_root, "architect")):
    source_root = os.path.join(template_root, "architect")
else:
    source_root = template_root

if not os.path.isdir(source_root):
    print(f"Template sourceRoot does not exist: {source_root}", file=sys.stderr)
    sys.exit(1)

selected["templateRoot"] = template_root
selected["sourceRoot"] = source_root
print(json.dumps(selected))
PY
}

print_templates() {
  local root="$1"
  local templates_json
  templates_json="$(list_templates_json "$root")"
  python3 - "$templates_json" <<'PY'
import json, sys
templates = json.loads(sys.argv[1])
if not templates:
    print("No Architect templates found.")
    sys.exit(1)
print("Architect templates found:")
for t in templates:
    default = " default" if t.get("default") else ""
    print(f"- {t.get('id')}@{t.get('version')} [{t.get('kind')}] {t.get('path')}{default}")
PY
}

is_protected_file() {
  local rel="$1"
  rel="${rel//\\//}"

  case "$rel" in
    README.md|reports/SKILL.md|.architect-template.json) return 1 ;;
    PROJECT.md|ASSIGNMENT.md|HANDOFF.md|reports/reports.registry.json) return 0 ;;
    pending/*|active/*|resolved/*|discontinued/*|archived/*) return 0 ;;
    reports/.cache/*) return 0 ;;
    reports/*.md) return 0 ;;
    *) return 1 ;;
  esac
}

CREATED=()
UPDATED=()
PRESERVED=()
BACKED_UP=()

add_unique() {
  local var_name="$1" value="$2"
  eval "local current=(\"\${${var_name}[@]:-}\")"
  local item
  for item in "${current[@]}"; do
    [[ "$item" == "$value" ]] && return
  done
  eval "${var_name}+=(\"$value\")"
}

copy_template_source() {
  local source_root="$1" target_architect="$2" mode="$3" dry_run="$4" backup_root="$5"

  if [[ "$mode" == "new" && -e "$target_architect" ]]; then
    echo "Install path already exists and mode is 'new': $target_architect" >&2
    exit 1
  fi

  if [[ ! -d "$target_architect" && "$dry_run" -eq 0 ]]; then
    mkdir -p "$target_architect"
  fi

  while IFS= read -r -d '' dir; do
    local rel dest
    rel="${dir#"$source_root"/}"
    [[ "$rel" == "$dir" ]] && continue
    dest="$target_architect/$rel"
    if [[ ! -d "$dest" ]]; then
      add_unique CREATED "architect/${rel//\\//}"
      [[ "$dry_run" -eq 0 ]] && mkdir -p "$dest"
    fi
  done < <(find "$source_root" -type d -print0)

  while IFS= read -r -d '' file; do
    local rel rel_norm dest dest_dir
    rel="${file#"$source_root"/}"
    rel_norm="${rel//\\//}"
    dest="$target_architect/$rel"
    dest_dir="$(dirname "$dest")"

    if [[ ! -e "$dest" ]]; then
      add_unique CREATED "architect/$rel_norm"
      if [[ "$dry_run" -eq 0 ]]; then
        mkdir -p "$dest_dir"
        cp -p "$file" "$dest"
      fi
      continue
    fi

    if [[ "$mode" == "merge" ]]; then
      add_unique PRESERVED "architect/$rel_norm"
      continue
    fi

    if [[ "$mode" == "overwrite" || "$mode" == "upgrade" ]]; then
      if is_protected_file "$rel_norm"; then
        add_unique PRESERVED "architect/$rel_norm"
        continue
      fi

      add_unique UPDATED "architect/$rel_norm"
      if [[ "$dry_run" -eq 0 ]]; then
        local backup_file="$backup_root/$rel"
        mkdir -p "$(dirname "$backup_file")"
        cp -p "$dest" "$backup_file"
        add_unique BACKED_UP "architect/.install-backups/$(basename "$backup_root")/$rel_norm"
        cp -p "$file" "$dest"
      fi
    fi
  done < <(find "$source_root" -type f -print0)
}

ensure_reports_registry() {
  local target_architect="$1" dry_run="$2"
  local reports_dir="$target_architect/reports"
  local registry="$reports_dir/reports.registry.json"

  if [[ ! -e "$registry" ]]; then
    add_unique CREATED "architect/reports/reports.registry.json"
    if [[ "$dry_run" -eq 0 ]]; then
      mkdir -p "$reports_dir"
      cat > "$registry" <<'JSON'
{
  "schemaVersion": 1,
  "updatedAt": null,
  "reports": []
}
JSON
    fi
  fi

  if [[ "$dry_run" -eq 0 ]]; then
    python3 -m json.tool "$registry" >/dev/null || {
      echo "Invalid JSON in reports registry: $registry" >&2
      exit 1
    }
  fi
}

write_provenance() {
  local target_architect="$1" base_json="$2" overlays_json="$3" dry_run="$4"
  local path="$target_architect/.architect-template.json"
  local existed=0
  [[ -e "$path" ]] && existed=1

  if [[ "$dry_run" -eq 0 ]]; then
    mkdir -p "$target_architect"
    python3 - "$path" "$base_json" "$overlays_json" "$INSTALLER_NAME" "$INSTALLER_VERSION" <<'PY'
import datetime, json, sys
path, base_json, overlays_json, installer_name, installer_version = sys.argv[1:6]
base = json.loads(base_json)
overlays = json.loads(overlays_json)
now = datetime.datetime.now(datetime.timezone.utc).astimezone().isoformat(timespec="seconds")
data = {
    "schemaVersion": 1,
    "installedAs": "architect",
    "installedAt": now,
    "installedFrom": {
        "templateId": base.get("id"),
        "templateVersion": base.get("version"),
        "sourcePath": base.get("path")
    },
    "overlays": [
        {
            "templateId": item.get("id"),
            "templateVersion": item.get("version"),
            "sourcePath": item.get("path")
        }
        for item in overlays
    ],
    "installer": {
        "name": installer_name,
        "version": installer_version
    }
}
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
  fi

  if [[ "$existed" -eq 1 ]]; then
    add_unique UPDATED "architect/.architect-template.json"
  else
    add_unique CREATED "architect/.architect-template.json"
  fi
}

print_list() {
  local title="$1"; shift
  [[ "$#" -eq 0 ]] && return
  printf '\n%s:\n' "$title"
  local item
  for item in "$@"; do
    printf -- '- %s\n' "$item"
  done
}

require_python
PROTOCOL_ROOT_RESOLVED="$(find_protocol_root)"

if [[ "$LIST_TEMPLATES" -eq 1 ]]; then
  print_templates "$PROTOCOL_ROOT_RESOLVED"
  exit 0
fi

DESTINATION_ROOT="$(find_destination_root "${DESTINATION:-.}")"
TARGET_ARCHITECT="$DESTINATION_ROOT/architect"
BACKUP_STAMP="$(date +%Y-%m-%d-%H%M%S)"
BACKUP_ROOT="$TARGET_ARCHITECT/.install-backups/$BACKUP_STAMP"

BASE_JSON="$(resolve_template_json "$PROTOCOL_ROOT_RESOLVED" "$TEMPLATE" "$VERSION")"
BASE_SOURCE="$(python3 - "$BASE_JSON" <<'PY'
import json, sys
print(json.loads(sys.argv[1])["sourceRoot"])
PY
)"

OVERLAY_JSON_ITEMS=()
for overlay in "${OVERLAYS[@]}"; do
  item_json="$(resolve_template_json "$PROTOCOL_ROOT_RESOLVED" "$overlay" "latest")"
  OVERLAY_JSON_ITEMS+=("$item_json")
done

copy_template_source "$BASE_SOURCE" "$TARGET_ARCHITECT" "$MODE" "$DRY_RUN" "$BACKUP_ROOT"
for item_json in "${OVERLAY_JSON_ITEMS[@]}"; do
  source="$(python3 - "$item_json" <<'PY'
import json, sys
print(json.loads(sys.argv[1])["sourceRoot"])
PY
)"
  copy_template_source "$source" "$TARGET_ARCHITECT" "$MODE" "$DRY_RUN" "$BACKUP_ROOT"
done

ensure_reports_registry "$TARGET_ARCHITECT" "$DRY_RUN"
OVERLAYS_JSON="$(python3 - "${OVERLAY_JSON_ITEMS[@]}" <<'PY'
import json, sys
print(json.dumps([json.loads(x) for x in sys.argv[1:]]))
PY
)"
write_provenance "$TARGET_ARCHITECT" "$BASE_JSON" "$OVERLAYS_JSON" "$DRY_RUN"

printf '\n'
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Architect Protocol dry run."
  echo "No files were written."
else
  echo "Architect Protocol install complete."
fi

BASE_LABEL="$(python3 - "$BASE_JSON" <<'PY'
import json, sys
x=json.loads(sys.argv[1])
print(f"{x.get('id')}@{x.get('version')}")
PY
)"

printf '\nDestination: %s\n' "$DESTINATION_ROOT"
printf 'Installed path: %s\n' "$TARGET_ARCHITECT"
printf 'Template: %s\n' "$BASE_LABEL"
printf 'Mode: %s\n' "$MODE"

if [[ "${#OVERLAY_JSON_ITEMS[@]}" -gt 0 ]]; then
  labels="$(python3 - "${OVERLAY_JSON_ITEMS[@]}" <<'PY'
import json, sys
print(", ".join(f"{json.loads(x).get('id')}@{json.loads(x).get('version')}" for x in sys.argv[1:]))
PY
)"
  printf 'Overlays: %s\n' "$labels"
fi

print_list "Created" "${CREATED[@]}"
print_list "Updated" "${UPDATED[@]}"
print_list "Preserved" "${PRESERVED[@]}"
print_list "Backed up" "${BACKED_UP[@]}"

printf '\nProvenance: architect/.architect-template.json\n'
