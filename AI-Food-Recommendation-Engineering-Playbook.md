# AI Food Recommendation — Engineering Playbook

> **Mục tiêu:** Xây dựng mini project theo quy trình engineering nhất quán.
> **Nguyên tắc:** Không bỏ qua specification, không tự ý phá vỡ rules, không thêm công nghệ nếu chưa có nhu cầu.
> **Mục đích:** Học. Mỗi giai đoạn chỉ học thêm tối đa 1 đến 2 công nghệ mới.

## Stack đã chốt

- **Frontend:** Next.js + TypeScript
- **UI:** Tailwind CSS + shadcn/ui + Lucide
- **Forms:** React Hook Form + Zod
- **Server state:** TanStack Query
- **GraphQL client:** GraphQL Code Generator sinh type TypeScript từ schema, gọi qua TanStack Query
- **Backend:** Python + FastAPI + Pydantic + Strawberry (GraphQL)
- **Auth:** Supabase Auth (email + password), FastAPI kiểm tra JWT
- **Data access:** SQLAlchemy + Alembic
- **Database:** Supabase PostgreSQL
- **Import dữ liệu:** `openpyxl` đọc file Excel
- **AI:** OpenAI SDK
- **Local environment:** Docker + Docker Compose
- **Deployment:** Vercel (FE) + Render (BE)
- **Testing:** Vitest + Testing Library, Pytest, Playwright
- **CI:** GitHub Actions

## Sau MVP

- Redis cache, chỉ khi đo được nhu cầu.
- Sentry để theo dõi lỗi production.
- AI web search khi DB không có món phù hợp.

---

## Step 1 — Requirements & Scope

- [x] Xác định problem statement và target users.
- [x] Viết PRD ngắn gọn.
- [x] Xác định MVP features và out-of-scope.
- [x] Viết user stories và acceptance criteria.
- [x] Xác định success criteria.
- [x] Định nghĩa profile người dùng theo account: bắt buộc điền ở lần đăng nhập đầu, sửa được bất cứ lúc nào.
- [x] Định nghĩa mô hình dữ liệu quán, món, giá (giá gắn với cặp quán và món) và file Excel mẫu để import.
- [x] Định nghĩa vai trò của AI: agent Baozi gọi tool backend, tool áp dụng mọi ràng buộc và chỉ trả món trong DB, agent hỏi lại, thử lại và giải thích thân thiện.
- [x] Viết bộ 20 đến 30 câu hỏi mẫu kèm kết quả mong đợi để đánh giá recommendation.

Kết quả: `docs/PRD.md`, `docs/eval-scenarios.md`, `wiki/decisions/2026-12-18-recommend-through-an-agent.md`.

**DoD:** Scope MVP và acceptance criteria được duyệt; không còn requirement mơ hồ cho các luồng chính.

## Step 1.5. Walking skeleton

- [x] Một trang frontend gọi một GraphQL query.
- [x] Query đọc một bảng qua repository.
- [x] CI chạy lint, type check, test và build.
- [ ] Deploy frontend lên Vercel và backend lên Render. Repo đã sẵn `render.yaml` và Dockerfile; các bước trong tài khoản ở `docs/deploy.md`.

**DoD:** Một thay đổi nhỏ đi được từ commit tới production qua CI.

## Step 2 — UI/UX & Design System

- [ ] Xác định user flows và wireframes.
- [ ] Chốt design principles.
- [ ] Định nghĩa design tokens: color, typography, spacing, radius, shadow, breakpoints.
- [ ] Thiết lập shadcn/ui và theme tokens.
- [ ] Chuẩn hóa component variants và states.
- [ ] Thiết kế responsive, loading, empty, error và accessibility states.

**Rules:**
- Không hardcode design values tùy tiện.
- Ưu tiên component dùng chung trước khi tạo component mới.
- Không tạo component trùng chức năng.
- Component phải dùng token và variants thống nhất.

**DoD:** Các màn hình MVP và component chính tuân thủ cùng một design system.

## Step 3 — Architecture & Technical Design

- [x] Chốt monorepo structure: `apps/frontend`, `apps/backend`, `docs`.
- [x] Vẽ system architecture.
- [x] Thiết kế database ERD.
- [x] Định nghĩa GraphQL schema và error format.
- [x] Thiết kế AI recommendation flow.
- [x] Ghi quyết định kỹ thuật quan trọng bằng ADR trong `wiki/decisions/`.

Kết quả: `wiki/ARCHITECTURE.md`, `docs/technical-design.md`, `wiki/decisions/2026-12-18-geocode-with-nominatim.md`.

**Rules:**
- Modular monolith; chưa dùng microservices.
- Router chỉ xử lý HTTP; business logic nằm trong service.
- Database access tập trung qua repository/data-access layer.
- AI provider integration tách khỏi business logic.
- Mọi thay đổi schema phải có migration.

**DoD:** Architecture, ERD và API contract đủ rõ để bắt đầu implementation.

## Step 4 — Project Setup & Engineering Rules

- [x] Khởi tạo frontend và backend.
- [x] Cấu hình TypeScript strict mode.
- [x] Cấu hình ESLint + Prettier cho frontend.
- [x] Cấu hình Ruff và type checking cho Python.
- [x] Cấu hình environment variables và `.env.example`.
- [x] Cấu hình Docker Compose cho local development.
- [x] Thiết lập Git workflow và Conventional Commits.

**Rules:**
- Không commit secrets hoặc `.env`.
- Không dùng `any` tùy tiện ở TypeScript.
- Python phải có type hints.
- Không tự ý thêm dependency hoặc thay đổi architecture.
- Dependency mới phải có lý do rõ ràng.

**DoD:** Developer có thể clone repository, cấu hình env và chạy project theo README.

## Step 5 — Implementation

- [ ] Implement database models và migrations.
- [ ] Implement đăng nhập bằng Supabase Auth.
- [ ] Implement script import file Excel quán, món, giá.
- [ ] Implement food queries.
- [ ] Implement profile người dùng (bắt buộc trong MVP).
- [ ] Implement recommendation filtering/ranking.
- [ ] Tích hợp OpenAI SDK với structured output.
- [ ] Validate và xử lý lỗi từ AI provider.
- [ ] Implement frontend theo design system.
- [ ] Tích hợp frontend với backend.

**Rules:**
- Backend là nguồn dữ liệu đáng tin cậy về món ăn và giá.
- Không để LLM tự bịa món ăn hoặc giá.
- Validate input và AI output.
- Giữ API contract nhất quán.
- Không đặt business logic trong UI components hoặc GraphQL resolvers.
- Mỗi task viết test cùng lúc với code: unit và integration bằng Pytest, component bằng Vitest + Testing Library, gồm cả validation, error handling và AI failure/fallback.

**DoD:** Các user stories trong MVP hoạt động end-to-end.

## Step 6 — Testing & Quality Assurance

- [ ] E2E tests cho critical user flows bằng Playwright.
- [ ] Kiểm tra responsive và accessibility cơ bản.

**DoD:** Critical flows có test; toàn bộ test và quality checks đều pass.

## Step 7 — CI/CD & Deployment

- [ ] Tạo GitHub Actions workflow.
- [ ] Chạy lint, type check, tests và build trong CI.
- [ ] Deploy frontend lên Vercel.
- [ ] Deploy backend container lên Render.
- [ ] Kết nối Supabase PostgreSQL.
- [ ] Tách environment development và production.
- [ ] Chạy database migrations an toàn khi deploy.

**DoD:** Production deployment hoạt động; secrets được quản lý an toàn; CI pass.

## Step 8 — Monitoring & Documentation

- [ ] Ghi log có cấu trúc cho backend.
- [ ] Ghi nhận chi phí và lỗi AI requests ở mức cần thiết.
- [ ] Cập nhật README: setup, run, test, deploy.
- [ ] Cập nhật API docs và ADR khi có thay đổi.
- [ ] Ghi lại known issues và giới hạn của MVP.

**DoD:** Người khác có thể hiểu, chạy, kiểm thử và triển khai project theo documentation.

---

## Pull Request Checklist

- [ ] Đáp ứng acceptance criteria.
- [ ] Tuân thủ architecture và coding standards.
- [ ] Không phá vỡ design system/API contract.
- [ ] Có tests phù hợp.
- [ ] Lint, type check, tests và build đều pass.
- [ ] Không chứa secrets hoặc dữ liệu nhạy cảm.
- [ ] Cập nhật documentation nếu cần.

## Project-wide Rules

1. Specification trước implementation.
2. Không tự ý thêm technology hoặc dependency.
3. Không bypass design system.
4. Không thay đổi database schema ngoài migration.
5. Món ăn và giá chỉ lấy từ DB. LLM chỉ chọn trong danh sách backend trả về. Dị ứng và chế độ ăn là filter cứng ở backend.
6. Không merge khi CI hoặc required checks thất bại.
7. Mọi thay đổi kiến trúc quan trọng phải có ADR.
8. Khi requirement chưa rõ, hỏi lại thay vì tự suy diễn.

## Definition of Done — Project MVP

- [ ] MVP features hoàn thành.
- [ ] Frontend và backend tích hợp ổn định.
- [ ] Database migrations chạy được.
- [ ] AI recommendation có validation và error handling.
- [ ] Critical tests pass.
- [ ] CI/CD hoạt động.
- [ ] Production deployment hoạt động.
- [ ] README và engineering rules đầy đủ.
