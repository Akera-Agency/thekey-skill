---
name: thekey
description: Manage TheKey LMS platform via CLI and API. Use when creating courses, chapters, learning objectives, quizzes, gamma slides, thumbnails, gradebook reports, or question reports on TheKey. Covers all coordinator and student operations. Triggers on mentions of TheKey, LMS, courses, learning objectives, Gamma slides, question reports, gradebook, or student management.
---

# TheKey LMS Skill

Interact with TheKey LMS using the `thekey` CLI and direct API calls via cookie-based auth.

## Prerequisites

- `thekey` CLI installed at `/root/.bun/bin/thekey` (v1.0.0)
- Auth config: `~/.config/thekey/auth.json`
- API spec reference: `~/clawd/credentials/thekey-api-spec.json`
- Dev accounts: `~/clawd/credentials/thekey-dev-accounts.json`

## Auth Setup

```bash
thekey auth status                                        # check current session
thekey auth login --email <email> --password <password>  # switch account
```

### Known Dev Accounts
| Role        | Email                         | Password      |
|-------------|-------------------------------|---------------|
| Student     | aziz@akera.agency             | Thekey@2025   |
| Coordinator | dev-coordinator@akera.agency  | Thekey@2025   |
| Admin       | asem-admin@thekey.sa          | Thekey@2025   |

### Token for Raw API Calls
```bash
ACCESS_TOKEN=$(cat ~/.config/thekey/auth.json | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['accessToken'])")
BASE="https://dev.api.thekey.sa"
```

---

## Courses

```bash
thekey courses list                              # list all courses
thekey courses get <id>                          # course details
thekey courses chapters <courseId>               # list chapters
thekey courses classrooms <courseId>             # list classrooms + enrolled users
thekey courses stats <courseId>                  # course statistics
```

### Create Course
```bash
# CLI (may fail with special characters — use API fallback)
thekey courses create --name "Course Title" --description "..."

# API fallback
curl -s -X POST "$BASE/courses" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title":"Course Title","description":"...","visible":false}'
```

### Update Course Visibility
```bash
thekey api patch /courses/<courseId> -d '{"visible":true}'
```

---

## Chapters

```bash
thekey courses chapters <courseId>    # list chapters
```

### Create Chapter
```bash
thekey api post /courses/<courseId>/chapters -d '{"title":"Chapter N : Title"}'
```

### Batch Create Chapters
```bash
for chapter in "Chapter 1 : Intro" "Chapter 2 : Deep Dive"; do
  thekey api post /courses/<courseId>/chapters \
    -d "{\"title\":\"$chapter\"}" | \
    python3 -c "import sys,json; d=json.load(sys.stdin); print(f'✓ {d[\"id\"]}: {d[\"title\"]}')"
done
```

---

## Learning Objectives (LOs)

```bash
thekey api get /courses/<courseId>/objectives                        # all LOs
thekey api get /courses/<courseId>/chapters/<chapterId>/objectives   # LOs per chapter
```

### Create LO
```bash
thekey api post /courses/<courseId>/chapters/<chapterId>/objectives \
  -d '{"title":"Action verb + measurable outcome."}'
```

### Batch Create LOs (curl loop)
```bash
create_obj() {
  curl -s -X POST "$BASE/courses/<courseId>/chapters/$1/objectives" \
    -H "Cookie: access_token=$ACCESS_TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"title\":\"$2\"}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(f'  ✓ [{d[\"id\"]}] {d[\"title\"]}')"
}
create_obj <chapterId> "Define X and explain how it differs from Y."
create_obj <chapterId> "Compute Z using the formula for W."
```

**LO Best Practice:** 4 LOs per chapter. Use Bloom's Taxonomy verbs:
`Define → Identify → Explain → Compute → Apply → Analyze → Evaluate → Synthesize`

---

## Objective Content (Videos, Slides, etc.)

### List content
```bash
thekey api get /courses/<courseId>/objectives/<objectiveId>/contents
```

### Add content (POST requires array)
```bash
curl -s -X POST "$BASE/courses/<courseId>/objectives/<objectiveId>/contents" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '[{"position":1,"type":"Video","content":{"url":"https://youtu.be/..."}}]'
```

### Update content
```bash
curl -s -X PATCH "$BASE/courses/<courseId>/objectives/<objectiveId>/contents" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '[{"id":<contentId>,"position":<pos>,"content":{"url":"https://youtu.be/NEW"}}]'
```

**Supported types:** `Video`, `GammaSlides`, `PDF`, `Heading`, `Text`, `Image`, `Link`, `CodeEmbed`, `Table`, `InteractiveContent`

> ⚠️ Content POST/PATCH **always requires an array** `[{...}]` — not a plain object.

---

## Gamma Slides (AI-Generated)

Full 5-step flow to generate and attach slides to an LO:

### Step 1 — Create session + base prompt
```bash
curl -s -X POST "$BASE/ai/gamma-lo/generate-base-prompt" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"objectiveId":<id>,"numSlides":8,"creativityLevel":"balanced"}'
# Returns: { sessionId, basePrompt, objectiveTitle, chapterTitle, courseTitle }
```

### Step 2 — Generate cards
```bash
curl -s -X POST "$BASE/ai/gamma-lo/sessions/<sessionId>/generate-cards" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"customPrompt":"<basePrompt text from step 1>"}'
# Returns: status, suggestedCards[], generatedPrompt
```

### Step 3 — Finalize with theme
```bash
curl -s -X POST "$BASE/ai/gamma-lo/sessions/<sessionId>/finalize" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"themeId":"etmj7n9rdxh75q1"}'
# Response may be empty (204) — proceed to step 4
```

### Step 4 — Poll session until completed
```bash
curl -s "$BASE/ai/gamma-lo/sessions/<sessionId>" \
  -H "Cookie: access_token=$ACCESS_TOKEN" | \
  python3 -c "import sys,json; d=json.load(sys.stdin); print(d['status'], d.get('gamma_url',''))"
# Wait for status = "completed" — then gamma_url is your live deck
```

### Step 5 — Save slides to LO
```bash
curl -s -X POST "$BASE/ai/gamma-lo/sessions/<sessionId>/save" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{}'
# Returns: { contentId, "Gamma content saved successfully" }
```

### Themes
```bash
curl -s "$BASE/ai/gamma-lo/themes" -H "Cookie: access_token=$ACCESS_TOKEN"
```
| Theme ID               | Name           |
|------------------------|----------------|
| `etmj7n9rdxh75q1`      | ATheKey EN     |
| `ywnjnsgi95bgh3v`      | ATheKey AR2    |
| `jjn3y5f0ow5n0r4`      | ATheKey AR1    |
| `consultant`           | Consultant     |
| `aurum`                | Aurum          |
| `default-light`        | Basic Light    |

---

## Course Thumbnail

### Generate image (DALL-E 3)
```bash
python3 /usr/lib/node_modules/openclaw/skills/openai-image-gen/scripts/gen.py \
  --model dall-e-3 --quality hd --size 1792x1024 --style vivid --count 1 \
  --prompt "Professional course thumbnail for <subject>. <style description>. Text-free." \
  --out-dir /tmp/course-thumb
```

### Upload to course (multipart — cookie auth, NOT Bearer)
```bash
curl -s -X POST "$BASE/courses/<courseId>/thumbnail" \
  -H "Cookie: access_token=$ACCESS_TOKEN" \
  -F "thumbnail=@/path/to/image.png;type=image/png"
```

> ⚠️ Bearer token (`Authorization: Bearer`) returns 401 for thumbnail upload. Use `Cookie` header only.

---

## Question Reports

### Fetch unresolved reports
```bash
curl -s "$BASE/courses/courses/<courseId>/child-question-reports?page=1&limit=50&status=unresolved" \
  -H "Cookie: access_token=$ACCESS_TOKEN" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'Total: {d[\"meta\"][\"total\"]} unresolved reports')
for r in d['data']:
    print(f'\n  [{r[\"status\"]}] {r[\"question_title\"]}')
    print(f'  Reports: {r[\"reports_count\"]} | Reason: {r[\"last_report_reason\"]}')
    if r.get('last_report_comment'):
        print(f'  Comment: \"{r[\"last_report_comment\"]}\"')
    print(f'  By: {r[\"last_reporter_name\"]} on {r[\"time_reported\"]}')
"
```

### Fetch all reports (all statuses)
```bash
curl -s "$BASE/courses/courses/<courseId>/child-question-reports?page=1&limit=50" \
  -H "Cookie: access_token=$ACCESS_TOKEN"
```

### Report object fields
| Field | Description |
|-------|-------------|
| `child_question_id` | Specific question variant ID |
| `question_id` | Internal question ID |
| `parent_question_id` | Parent question block ID |
| `question_title` | Question name |
| `reports_count` | Number of student flags |
| `status` | `unresolved` / `resolved` |
| `last_report_reason` | `incorrect_answer`, `other`, `unclear` |
| `last_report_comment` | Student's written comment |
| `last_reporter_name` | Student name |
| `last_reporter_email` | Student email (KSU format: `44XXXXXXX@student.ksu.edu.sa`) |
| `time_reported` | Date of last report (MM/DD/YYYY) |
| `assignments_with_reports_count` | How many assignments have this question flagged |

> ⚠️ **Path quirk:** The endpoint is `/courses/courses/<id>/child-question-reports` — double `/courses/courses/`. This is intentional. The CLI base path prefixes `/courses` and the route starts with `/courses/<id>/`.

---

## Questions

```bash
thekey api get /courses/objectives/<objectiveId>/questions          # list questions
thekey api get /courses/objectives/<objectiveId>/questions/<id>     # single question
```

### AI Question Generation
```bash
thekey ai questions --help
```

---

## Gradebook

```bash
thekey gradebook summary <classroomId>     # overview: grade distribution, time on platform
thekey gradebook performance <classroomId> # per-student: grades, attempts, learning status
thekey gradebook export <classroomId>      # export grades CSV
thekey gradebook student <studentId>       # individual student overview
thekey gradebook flags <studentId>         # student flags
thekey gradebook time <studentId>          # student time distribution
```

### Performance Analysis Script
```bash
thekey gradebook performance <classroomId> | python3 -c "
import sys, json
d = json.load(sys.stdin)
students = d.get('students', [])
active = [s for s in students if s.get('totalAttempts', 0) > 0]
grades = [float(s['averageGrade']) for s in active if float(s.get('averageGrade', 0)) > 0]
if grades:
    print(f'Active: {len(active)}/{len(students)} | Avg: {sum(grades)/len(grades):.1f}% | High: {max(grades):.1f}% | Low: {min(grades):.1f}%')
for s in sorted(active, key=lambda x: float(x.get('averageGrade',0)), reverse=True)[:5]:
    print(f'  {s[\"name\"]:30s} {s[\"averageGrade\"]}% ({s[\"totalAttempts\"]} attempts)')
"
```

---

## Quizzes (Student Role)

```bash
thekey quizzes status <objectiveId>        # mastery status for an LO
thekey quizzes eligibility <objectiveId>   # check if quiz is available
thekey quizzes start <objectiveId>         # start practice quiz → returns attemptId
thekey quizzes questions <attemptId>       # get questions for the attempt
thekey quizzes submit <attemptId>          # submit answers
thekey quizzes complete <attemptId>        # complete quiz
```

---

## Raw API Escape Hatch

```bash
thekey api get /path
thekey api post /path -d '{"key":"value"}'
thekey api patch /path -d '{"key":"value"}'
thekey api put /path -d '{"key":"value"}'
thekey api delete /path
```

---

## Gotchas & Known Issues

| Issue | Fix |
|-------|-----|
| `thekey courses create` fails with special chars | Use `thekey api post /courses -d '{...}'` |
| Thumbnail upload returns 401 with Bearer token | Use `Cookie: access_token=...` header |
| Content POST returns "Expected object" | Wrap payload in array: `[{...}]` |
| Gamma finalize returns empty response | Normal (204) — poll session GET for status |
| Question reports path has double `/courses/courses/` | Intentional — don't fix it |
| `thekey auth whoami` returns empty JSON | Use `thekey auth status` instead |

---

## See Also

- API spec: `~/clawd/credentials/thekey-api-spec.json`
- Dev accounts: `~/clawd/credentials/thekey-dev-accounts.json`
- Course IDs reference: `references/course-ids.md`
