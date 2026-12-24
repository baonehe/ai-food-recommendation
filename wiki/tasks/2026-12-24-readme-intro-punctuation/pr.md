# Pull request

## Issue

Yêu cầu là sửa dấu câu của một câu trong phần giới thiệu của `README.md` mà không đổi nghĩa.

## Solution

`README.md`: câu thứ hai của phần giới thiệu bỏ dấu phẩy trước "and never claims", vì "suggests" và "claims" có chung chủ ngữ "It".

## Danger

Risk low: a text, style, or position change that quick-gate accepted.

## Deployment

Not recorded.

## Test Result

- Không thêm file test, vì một test cố định cho một dấu phẩy sẽ hỏng mỗi khi câu đó được sửa và không bắt được lỗi thật nào
- `grep -c "from the database and never claims to know what a dish contains\." README.md`: 0 trước khi sửa, 1 sau khi sửa
- Full suite (`baozi test-run .`): 355 pass, 0 fail, gồm backend 295 và frontend 60. Không test nào trong số này đọc `README.md`
- Review bởi `baozi-code-reviewer`: không có finding nào
