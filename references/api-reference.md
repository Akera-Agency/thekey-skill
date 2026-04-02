# TheKey API Reference

> Base URL: `https://dev.api.thekey.sa`
> Auth: Cookie `access_token=<token>`

## Courses
| Method | Path | Description |
|--------|------|-------------|
| GET | `/courses` | List courses (filtered by role) |
| POST | `/courses` | Create course |
| GET | `/courses/:id` | Get course |
| PATCH | `/courses/:id` | Update course |
| DELETE | `/courses/:id` | Delete course |
| POST | `/courses/:id/thumbnail` | Upload thumbnail (multipart) |
| GET | `/courses/:id/chapters` | Via CLI: `thekey courses chapters <id>` |
| POST | `/courses/:id/chapters` | Create chapter |
| GET | `/courses/:id/classrooms` | List classrooms |
| GET | `/courses/:id/objectives` | All LOs for course |
| GET | `/courses/:id/stats` | Course statistics |

## Chapters
| Method | Path | Description |
|--------|------|-------------|
| GET | `/courses/:courseId/chapters/:chapterId/objectives` | LOs for chapter |
| POST | `/courses/:courseId/chapters/:chapterId/objectives` | Create LO |
| PATCH | `/courses/:courseId/chapters/:chapterId/objectives/:objectiveId` | Update LO |
| DELETE | `/courses/:courseId/chapters/:chapterId/objectives/:objectiveId` | Delete LO |

## Objectives & Content
| Method | Path | Description |
|--------|------|-------------|
| GET | `/courses/:courseId/objectives/:objectiveId/contents` | List content |
| POST | `/courses/:courseId/objectives/:objectiveId/contents` | Add content (array) |
| PATCH | `/courses/:courseId/objectives/:objectiveId/contents` | Update content (array) |
| DELETE | `/courses/:courseId/objectives/:objectiveId/contents` | Delete content |

## Questions
| Method | Path | Description |
|--------|------|-------------|
| GET | `/courses/objectives/:objectiveId/questions` | List questions |
| GET | `/courses/objectives/:objectiveId/questions/:id` | Get question |
| GET | `/courses/objectives/:objectiveId/questions/:id/reports` | Reports for question |

## Question Reports
| Method | Path | Description |
|--------|------|-------------|
| GET | `/courses/courses/:courseId/child-question-reports` | All reports for course |

Query params: `page`, `limit`, `status` (`unresolved`/`resolved`)

> ⚠️ Note the double `/courses/courses/` prefix — this is correct.

## Gradebook
| Method | Path | Description |
|--------|------|-------------|
| GET | `/gradebook/:classroomId/summary` | Grade overview |
| GET | `/gradebook/:classroomId/performance` | Per-student performance |
| GET | `/gradebook/:classroomId/export` | Export CSV |
| GET | `/gradebook/student/:studentId` | Student overview |

## Gamma Slides (AI)
| Method | Path | Description |
|--------|------|-------------|
| POST | `/ai/gamma-lo/generate-base-prompt` | Step 1: Create session + base prompt |
| POST | `/ai/gamma-lo/sessions/:id/generate-cards` | Step 2: Generate slide cards |
| POST | `/ai/gamma-lo/sessions/:id/finalize` | Step 3: Finalize with theme |
| GET | `/ai/gamma-lo/sessions/:id` | Check status / get gamma_url |
| POST | `/ai/gamma-lo/sessions/:id/save` | Step 5: Attach slides to LO |
| GET | `/ai/gamma-lo/themes` | List available themes |
| POST | `/ai/gamma-lo/sessions/:id/recover` | Recover stuck session |

## AI Features
| Method | Path | Description |
|--------|------|-------------|
| POST | `/ai/course-outline/upload` | Upload content for outline generation |
| GET | `/ai/gamma-lo/objectives-with-slides/:courseId` | LOs with slide status |

## Auth
| Method | Path | Description |
|--------|------|-------------|
| POST | `/auth/login` | Login → returns exchangeToken |
| POST | `/auth/exchange-token` | Exchange token → sets cookies |
| POST | `/auth/refresh-token` | Refresh access token |
| GET | `/auth/protected/me` | Current user info |
| POST | `/auth/protected/logout` | Logout |

## Community
| Method | Path | Description |
|--------|------|-------------|
| POST | `/community/student/upload-files` | Upload community file |

## Upload
| Method | Path | Description |
|--------|------|-------------|
| POST | `/upload` | Generic file upload |
