# Pull request

## Issue

Mỗi lần kiểm tra bản build, một file do máy tự sinh lại bị ghi đè trong khi git đang theo dõi nó. Người làm trên repo thấy thay đổi mà mình không hề sửa, và một bản copy thừa đã lọt vào commit `03ef63e`.

## Solution

Bỏ track `apps/frontend/next-env.d.ts` và thêm nó vào `.gitignore`, vì `next build` tự sinh lại file này. Xóa bản copy thừa `wiki/tasks/2026-12-22-database-reachability-query/full-check.restored/`.

Thêm một test vào `tests/test_ci_workflow.py`, file CI đã chạy sẵn, để báo lỗi nếu `next-env.d.ts` bị track lại.

## Danger

Risk low: a text, style, or position change that quick-gate accepted.

Khi pull thay đổi này, git xóa `next-env.d.ts` trên máy cho tới lần build kế tiếp. `tsc --noEmit` vẫn pass khi thiếu file. Rollback bằng cách revert commit.

## Deployment

Không cần làm gì thêm.

## Test Result

- `python3 tests/test_ci_workflow.py`: test mới fail trước khi sửa; sau khi sửa 5 pass, 0 fail
- Full suite: backend 152 pass, frontend 39 pass
- `npx tsc --noEmit`: pass khi không có `next-env.d.ts`
- `npm run build`: pass, sinh lại file và git báo ignored
- Review: `baozi-code-reviewer` không có finding trên diff

Chưa test: một lần chạy CI, và khởi động container frontend từ một bản clone mới.
