#!/usr/bin/env bash
# thekey-api.sh — Helper wrapper for TheKey LMS API
# Usage: source this file or call functions directly

set -euo pipefail

THEKEY_CONFIG="${HOME}/.config/thekey/auth.json"
THEKEY_BASE="https://dev.api.thekey.sa"

# ─── Auth ─────────────────────────────────────────────────────────────────────

thekey_token() {
  python3 -c "import sys,json; d=json.load(open('${THEKEY_CONFIG}')); print(d['accessToken'])"
}

thekey_curl() {
  local method="$1"
  local path="$2"
  shift 2
  local token
  token=$(thekey_token)
  curl -s -X "$method" "${THEKEY_BASE}${path}" \
    -H "Cookie: access_token=${token}" \
    "$@"
}

thekey_get()   { thekey_curl GET   "$1"; }
thekey_delete(){ thekey_curl DELETE "$1"; }
thekey_post()  { thekey_curl POST   "$1" -H "Content-Type: application/json" -d "$2"; }
thekey_patch() { thekey_curl PATCH  "$1" -H "Content-Type: application/json" -d "$2"; }

# ─── Courses ──────────────────────────────────────────────────────────────────

list_courses() {
  thekey_get "/courses" | python3 -c "
import sys, json
d = json.load(sys.stdin)
courses = d.get('courses', d) if isinstance(d, dict) else d
print(f'Total: {len(courses)} courses\n')
for c in courses:
    visible = '✅' if c.get('visible') else '🔒'
    print(f'{visible} ID:{c[\"id\"]:4d} | {c[\"title\"]}')
"
}

create_course() {
  local title="$1"
  local description="${2:-}"
  thekey_post "/courses" "{\"title\":\"${title}\",\"description\":\"${description}\",\"visible\":false}" | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'✓ Course created: ID={d[\"id\"]} | {d[\"title\"]}')"
}

list_chapters() {
  local course_id="$1"
  thekey_get "/courses/${course_id}/chapters" | python3 -c "
import sys, json
chapters = json.load(sys.stdin)
for ch in chapters:
    print(f'ID:{ch[\"id\"]} pos:{ch[\"position\"]} | {ch[\"title\"]}')
"
}

create_chapter() {
  local course_id="$1"
  local title="$2"
  thekey_post "/courses/${course_id}/chapters" "{\"title\":\"${title}\"}" | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'  ✓ Ch {d[\"id\"]}: {d[\"title\"]}')"
}

# ─── Learning Objectives ──────────────────────────────────────────────────────

list_objectives() {
  local course_id="$1"
  thekey_get "/courses/${course_id}/objectives" | python3 -c "
import sys, json
data = json.load(sys.stdin)
for obj in data:
    print(f'LO {obj[\"id\"]:5d} | Ch{obj.get(\"chapter_id\",\"?\")} | {obj[\"title\"]}')
"
}

create_objective() {
  local course_id="$1"
  local chapter_id="$2"
  local title="$3"
  local token
  token=$(thekey_token)
  curl -s -X POST "${THEKEY_BASE}/courses/${course_id}/chapters/${chapter_id}/objectives" \
    -H "Cookie: access_token=${token}" \
    -H "Content-Type: application/json" \
    -d "{\"title\":\"${title}\"}" | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'  ✓ [{d[\"id\"]}] {d[\"title\"]}')"
}

# ─── Question Reports ─────────────────────────────────────────────────────────

question_reports() {
  local course_id="$1"
  local status="${2:-unresolved}"
  thekey_get "/courses/courses/${course_id}/child-question-reports?page=1&limit=50&status=${status}" | python3 -c "
import sys, json
d = json.load(sys.stdin)
total = d['meta']['total']
print(f'Total {\"$status\" if \"$status\" else \"all\"} reports: {total}')
if total == 0:
    print('  No reports found.')
    exit()
for r in d['data']:
    print(f'\n  [{r[\"status\"]}] {r[\"question_title\"]}')
    print(f'  Reports: {r[\"reports_count\"]} | Reason: {r[\"last_report_reason\"]}')
    if r.get(\"last_report_comment\"):
        print(f'  Comment: \"{r[\"last_report_comment\"]}\"')
    print(f'  By: {r[\"last_reporter_name\"]} ({r[\"last_reporter_email\"]}) on {r[\"time_reported\"]}')
"
}

# ─── Gradebook ────────────────────────────────────────────────────────────────

gradebook_summary() {
  local classroom_id="$1"
  thekey gradebook performance "$classroom_id" | python3 -c "
import sys, json
d = json.load(sys.stdin)
students = d.get('students', [])
active = [s for s in students if s.get('totalAttempts', 0) > 0]
not_started = sum(1 for s in students if s.get('learningStatus') == 'Not Started')
in_progress = sum(1 for s in students if s.get('learningStatus') == 'In Progress')
completed = sum(1 for s in students if s.get('learningStatus') == 'Completed')
grades = [float(s['averageGrade']) for s in active if float(s.get('averageGrade', 0)) > 0]

print(f'Enrolled: {len(students)} | Active: {len(active)} | Not Started: {not_started} | In Progress: {in_progress} | Completed: {completed}')
if grades:
    print(f'Avg grade: {sum(grades)/len(grades):.1f}% | High: {max(grades):.1f}% | Low: {min(grades):.1f}%')
    print(f'≥90%%: {sum(1 for g in grades if g>=90)} | ≥70%%: {sum(1 for g in grades if g>=70)} | <50%%: {sum(1 for g in grades if g<50)}')
print('\nTop 5:')
for s in sorted(active, key=lambda x: float(x.get('averageGrade',0)), reverse=True)[:5]:
    print(f'  {s[\"name\"]:30s} {s[\"averageGrade\"]}% ({s[\"totalAttempts\"]} attempts)')
"
}

# ─── Thumbnail ────────────────────────────────────────────────────────────────

upload_thumbnail() {
  local course_id="$1"
  local image_path="$2"
  local token
  token=$(thekey_token)
  curl -s -X POST "${THEKEY_BASE}/courses/${course_id}/thumbnail" \
    -H "Cookie: access_token=${token}" \
    -F "thumbnail=@${image_path};type=image/png" | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'✓ Thumbnail uploaded: {d[\"thumbnail\"][\"url\"]}')"
}

# ─── Usage ────────────────────────────────────────────────────────────────────

usage() {
  cat << EOF
TheKey API Helper — Available functions:
  list_courses
  create_course <title> [description]
  list_chapters <courseId>
  create_chapter <courseId> <title>
  list_objectives <courseId>
  create_objective <courseId> <chapterId> <title>
  question_reports <courseId> [status=unresolved|resolved]
  gradebook_summary <classroomId>
  upload_thumbnail <courseId> <imagePath>
EOF
}

# Run function if called directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  if [[ $# -eq 0 ]]; then usage; exit 0; fi
  "$@"
fi
