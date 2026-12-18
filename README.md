# Website học tập Tin học THPT

Website dành cho Trường THPT Phạm Văn Đồng-Phước Hậu. Frontend chạy GitHub Pages; xác thực và dữ liệu trực tuyến sử dụng Supabase.

## Tệp chính
- `index.html`, `style.css`, `app.js`: giao diện và ứng dụng.
- `supabase/schema.sql`: bảng dữ liệu, trigger tạo hồ sơ, Row Level Security (RLS).
- Tài khoản đăng ký mặc định là học sinh; giáo viên được quản trị viên cấp quyền.

## A. Tạo backend Supabase
1. Tạo dự án tại https://supabase.com/dashboard.
2. Vào Project Settings > API, sao chép Project URL và anon/public key.
3. Sửa hai hằng `SUPABASE_URL` và `SUPABASE_ANON_KEY` trong `app.js`. Chỉ dùng anon/publishable key ở trình duyệt; tuyệt đối không đưa service_role key vào mã frontend.
4. Mở SQL Editor, chạy toàn bộ `supabase/schema.sql`.
5. Đăng ký tài khoản giáo viên từ website, xác nhận email nếu được yêu cầu.
6. Trong SQL Editor, cấp vai trò teacher cho tài khoản đó:
   `update public.profiles set role='teacher' where id=(select id from auth.users where email='EMAIL_GIAO_VIEN');`

## B. GitHub Pages
1. Đưa các tệp ở repository root lên nhánh `main`.
2. Vào Settings > Pages.
3. Chọn Deploy from a branch, branch `main`, folder `/(root)`, Save.
4. Địa chỉ dự kiến: https://qdaitienthptpvd-1976.github.io/tin-hoc-thpt/

## C. Tính năng phiên bản khởi tạo
- Đăng ký/đăng nhập qua Supabase Auth.
- Hồ sơ phân vai học sinh/giáo viên.
- Giáo viên tạo lớp và mã tham gia.
- Học sinh tham gia lớp bằng mã.
- Cơ sở dữ liệu có cấu trúc cho bài tập, câu hỏi và bài nộp.
- RLS bảo vệ dữ liệu ở cấp database.

## Lưu ý triển khai
Phiên bản này là nền tảng backend-connected MVP: đăng nhập, hồ sơ, tạo lớp và tham gia lớp đã được nối vào Supabase sau khi cấu hình. Các màn hình soạn bài, tạo đề, làm bài, chấm điểm, báo cáo và quản lý học sinh cần được phát triển tiếp trên nền schema đã có. GitHub Pages chỉ phục vụ frontend; Supabase là backend. Không lưu bí mật server-side trong repository công khai.


## D. Tạo và chấm bài trắc nghiệm
Sau khi cập nhật schema mới nhất, giáo viên đăng nhập, tạo lớp, chọn lớp ở mục "Giao bài và tạo trắc nghiệm", nhập tiêu đề/mô tả và JSON câu hỏi. Ví dụ:

```json
[
  {
    "prompt": "HTML là viết tắt của cụm từ nào?",
    "options": [
      "HyperText Markup Language",
      "HighText Machine Language",
      "Hyper Tool Multi Language",
      "Home Tool Markup Language"
    ],
    "answer": 0
  }
]
```

Học sinh tham gia lớp bằng mã, mở bài tập, chọn đáp án và nộp bài. Điểm được tính ở hàm PostgreSQL phía máy chủ. Đáp án đúng không được gửi về trình duyệt học sinh; học sinh cũng không có quyền ghi hoặc tự sửa điểm trực tiếp vào bảng submissions.

## E. Cập nhật schema
Nếu đã chạy phiên bản SQL trước đó, chạy lại toàn bộ `supabase/schema.sql` phiên bản mới nhất trong SQL Editor. Các lệnh tạo bảng dùng `if not exists`; các policy/function cập nhật mới có lệnh thay thế/xóa policy cũ tương ứng. Kiểm tra thông báo SQL Editor để chắc chắn không có lỗi.

## F. Lưu ý quyền giáo viên
Tạo tài khoản qua giao diện trước, xác nhận email. Sau đó chạy câu lệnh cấp vai trò teacher trong mục A. Không cho phép người dùng tự chọn vai trò khi đăng ký. Chỉ quản trị viên có quyền truy cập Supabase mới được cấp vai trò.
