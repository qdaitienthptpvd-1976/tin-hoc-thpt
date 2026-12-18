# Website học tập Tin học THPT – GitHub Pages

**Trường THPT Phạm Văn Đồng-Phước Hậu**

Phiên bản này triển khai theo phương án miễn phí, chỉ dùng GitHub Pages. Không yêu cầu Supabase, máy chủ riêng, cơ sở dữ liệu trực tuyến hay khóa API.

## Cấu trúc
- `index.html`: trang chủ và bố cục giao diện.
- `style.css`: thiết kế responsive cho máy tính, máy tính bảng và điện thoại.
- `app.js`: nội dung chủ đề mẫu, bài học, trắc nghiệm và lưu tiến độ bằng localStorage.

## Bật GitHub Pages
1. Mở repository: https://github.com/qdaitienthptpvd-1976/tin-hoc-thpt
2. Chọn **Settings → Pages**.
3. Tại **Build and deployment**, chọn **Deploy from a branch**.
4. Chọn branch **main**, folder **/(root)**, nhấn **Save**.
5. Đợi GitHub hoàn tất triển khai. Địa chỉ website:
   https://qdaitienthptpvd-1976.github.io/tin-hoc-thpt/

## Tính năng
- Nội dung học tập phân theo khối 10, 11, 12.
- Hiển thị mục tiêu và kiến thức trọng tâm từng chủ đề.
- Câu hỏi trắc nghiệm và chấm điểm ngay trên trình duyệt.
- Lưu tên người học và tiến độ học tập bằng localStorage.
- Giao diện tương thích màn hình nhỏ.

## Lưu ý quan trọng
- Đây là website tĩnh. Không có đăng nhập bảo mật, phân quyền giáo viên/học sinh, đồng bộ dữ liệu nhiều người dùng hoặc cơ sở dữ liệu tập trung.
- Dữ liệu tiến độ nằm trong trình duyệt và thiết bị hiện tại. Xóa dữ liệu trình duyệt có thể làm mất tiến độ.
- Nội dung bài học trong phiên bản khởi tạo là nội dung tóm lược theo các chủ đề Tin học THPT để làm khung phát triển. Cần đối chiếu SGK Kết nối tri thức từng lớp, từng bài và kế hoạch giáo dục của nhà trường trước khi sử dụng như học liệu chính thức.
- Không nhập thông tin cá nhân nhạy cảm của học sinh vào website.

## Cập nhật nội dung
Chỉnh sửa mảng `courses` và `quizzes` trong `app.js`, sau đó commit thay đổi lên nhánh main. GitHub Pages sẽ tự triển khai lại.
