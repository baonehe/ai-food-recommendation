# AI Food Recommendation — Engineering Playbook

> **Mục tiêu:** Xây dựng mini project theo quy trình engineering nhất quán.
> **Nguyên tắc:** Không bỏ qua specification, không tự ý phá vỡ rules, không thêm công nghệ nếu chưa có nhu cầu.
> **Mục đích:** Học. Mỗi giai đoạn chỉ học thêm tối đa 1 đến 2 công nghệ mới.

Trang này chỉ giữ việc còn phải làm và các rules đang áp dụng. Step 1, Step 1.5, Step 3, Step 4 và Step 7 (CI/CD, deploy, hai môi trường dev và production) đã xong. Kết quả của chúng ghi ở mục Done trong `docs/roadmap.md`, kiến trúc ở `docs/architecture/`. Thứ tự làm tiếp theo các milestone trong `docs/roadmap.md`.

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

## Step 2 — UI/UX & Design System

Milestone M5 trong `docs/roadmap.md`.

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

## Step 3 — Architecture (đã xong, rules vẫn áp dụng)

**Rules:**
- Modular monolith; chưa dùng microservices.
- Entry point (GraphQL resolver, CLI) chỉ xử lý transport; business logic nằm trong use case và domain.
- Database access chỉ qua repository: port ở `application/`, adapter Postgres ở `adapters/`.
- AI provider nằm sau port `ChatProvider`, tách khỏi business logic.
- Mọi thay đổi schema phải có migration.
- Import chỉ đi một chiều: backend hướng vào trong (Hexagonal), frontend từ trên xuống dưới (Feature-Sliced Design). Chi tiết trong `docs/architecture/`.

## Step 4 — Project Setup (đã xong, rules vẫn áp dụng)

**Rules:**
- Không commit secrets hoặc `.env`.
- Không dùng `any` tùy tiện ở TypeScript.
- Python phải có type hints.
- Không tự ý thêm dependency hoặc thay đổi architecture.
- Dependency mới phải có lý do rõ ràng.

## Step 5 — Implementation

Milestone R1, R2, M2, M3, M4, M6 trong `docs/roadmap.md`.

- [ ] Implement database models và migrations cho profile, chat, choice, agent turn.
- [ ] Implement đăng nhập bằng Supabase Auth.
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

Milestone M7 trong `docs/roadmap.md`.

- [ ] E2E tests cho critical user flows bằng Playwright.
- [ ] Kiểm tra responsive và accessibility cơ bản.

**DoD:** Critical flows có test; toàn bộ test và quality checks đều pass.

## Step 8 — Monitoring & Documentation

Milestone M8 trong `docs/roadmap.md`.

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
5. Món ăn và giá chỉ lấy từ DB. LLM chỉ chọn trong danh sách backend trả về. Dữ liệu không có thành phần món nên không lọc dị ứng; mọi kết quả hiện cảnh báo "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán". Chay và món tránh trong profile vẫn là ràng buộc cứng ở backend.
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
