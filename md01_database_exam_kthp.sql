CREATE DATABASE md01_kthp;

CREATE SCHEMA IF NOT EXISTS edusmart;

-- Bảng Students (học viên)
CREATE TABLE edusmart.students(
  mahv VARCHAR(10) PRIMARY KEY ,
  hoten VARCHAR(100) NOT NULL ,
  email VARCHAR(100) UNIQUE ,
  sdt VARCHAR(15),
  ngaysinh DATE
);

-- Bảng khóa học
CREATE TABLE edusmart.courses(
  makh VARCHAR(10) PRIMARY KEY ,
  tenkh VARCHAR(100) NOT NULL ,
  theloai VARCHAR(50),
  hocphi NUMERIC(12,2) CHECK ( hocphi >= 0 ) ,
  soluonghv INT DEFAULT 0
);

-- Bảng 3
CREATE TABLE edusmart.enrollments(
  madk VARCHAR(10) PRIMARY KEY ,
  mahv VARCHAR(10) NOT NULL ,
  makh VARCHAR(10) NOT NULL ,
  ngaydangky DATE DEFAULT CURRENT_DATE,
  trangthai VARCHAR(50),
  FOREIGN KEY (mahv) REFERENCES edusmart.students(mahv),
  FOREIGN KEY (makh) REFERENCES edusmart.courses(makh)
);

-- Bảng 4
CREATE TABLE edusmart.payments(
  matt VARCHAR(10) PRIMARY KEY ,
  madk VARCHAR(10) NOT NULL ,
  phuongthuc VARCHAR(50),
  ngaytt DATE,
  sotien NUMERIC(12,2) CHECK ( sotien >= 0 ),
  FOREIGN KEY (madk) REFERENCES edusmart.enrollments(madk)
);

-- Thêm dữ liệu bảng
INSERT INTO edusmart.students(mahv, hoten, email, sdt, ngaysinh)
VALUES ('S001','Nguyen Van An','an.n@example.com','0981234567','1999-10-11'),
       ('S002','Tran Thi Binh','binh.t@example.com','0902345678','1992-01-02'),
       ('S003','Le Minh Chau','chau.l@example.com','0913456789','2001-11-02'),
       ('S004','Pham Quoc Dat','dat.p@example.com','0984567890','1998-02-11'),
       ('S005','Vo Thanh Em','em.v@example.com','0935678901','1998-03-02');

INSERT INTO edusmart.courses(makh, tenkh, theloai, hocphi)
VALUES ('C001','Python Basic','Lập trình',' 1200000'),
       ('C002','Digital Mkt','Marketing',' 850000'),
       ('C003','Data Analysis','Phân tích dữ liệu',' 1500000'),
       ('C004','UI/UX Design','Thiết kế',' 1000000'),
       ('C005','Advanced Java','Lập trình',' 1800000');

INSERT INTO edusmart.enrollments(madk, mahv, makh, ngaydangky, trangthai)
VALUES ('EN001','S001','C001','2025-06-01','Đang học'),
       ('EN002','S002','C001','2025-06-02','Hoàn thành'),
       ('EN003','S003','C001','2025-06-03','Hoàn thành'),
       ('EN004','S004','C002','2025-06-04','Đã hủy'),
       ('EN005','S005','C003','2025-06-05','Đang học');

INSERT INTO edusmart.payments(matt, madk, phuongthuc, ngaytt, sotien)
VALUES ('PA001','EN001','Credit Card','2025-06-01',1200000),
       ('PA002','EN002','E-Wallet','2025-06-02',1200000),
       ('PA003','EN003','Bank Transfer','2025-06-04',1200000),
       ('PA004','EN004','Credit Card','2025-06-05',850000);

UPDATE edusmart.courses
SET hocphi = hocphi * 0.8
WHERE theloai = 'Lập trình';

DELETE FROM edusmart.enrollments
WHERE mahv = 'S001';

DELETE FROM edusmart.payments
WHERE madk IN (SELECT madk FROM edusmart.enrollments WHERE mahv = 'S001');

SELECT
    e.madk,
    s.hoten,
    c.tenkh,
    p.ngaytt,
    p.sotien
FROM edusmart.enrollments e
JOIN edusmart.students s ON e.mahv = s.mahv
JOIN edusmart.courses c ON e.makh  = c.makh
JOIN edusmart.payments p ON e.madk = p.madk
ORDER BY p.ngaytt DESC ;

SELECT mahv, hoten, sdt
FROM edusmart.students
WHERE sdt LIKE '098%'
    AND EXTRACT(YEAR FROM ngaysinh)= 1998;

SELECT makh, tenkh, hocphi
FROM  edusmart.courses
ORDER BY makh ASC
LIMIT 2 OFFSET 2;

SELECT
    s.mahv,
    s.hoten,
    c.tenkh,
    COALESCE(p.sotien,0) AS SoTienThanhToan
FROM edusmart.students s
JOIN edusmart.enrollments e ON s.mahv = e.mahv
JOIN edusmart.courses c ON e.makh = c.makh
LEFT JOIN edusmart.payments p ON e.madk = p.madk;

SELECT
    c.makh,
    c.tenkh,
    count(e.madk) AS TongLuotDangKy,
    sum(p.sotien) AS TongDoanhThu
FROM edusmart.courses c
JOIN edusmart.enrollments e ON c.makh = e.makh
JOIN edusmart.payments p on e.madk = p.madk
GROUP BY  c.makh, c.tenkh
HAVING count(e.madk) >= 2;

SELECT
    e.madk,
    s.mahv,
    s.hoten,
    e.ngaydangky
FROM edusmart.enrollments e
JOIN edusmart.students s ON e.mahv = s.mahv
LEFT JOIN edusmart.payments p on e.madk = p.madk
WHERE  p.matt IS NULL ;

SELECT
    s.mahv,
    s.hoten,
    s.email,
    sum(p.sotien) AS TongTienChiTra
FROM edusmart.students s
JOIN edusmart.enrollments e ON s.mahv = e.mahv
JOIN edusmart.payments p on e.madk = p.madk
GROUP BY s.mahv, s.hoten, s.email
HAVING sum(p.sotien) >= 1000000;

CREATE OR REPLACE VIEW vw_RencentEnrollments AS
SELECT
    s.hoten,
    c.tenkh,
    e.ngaydangky,
    e.trangthai
FROM edusmart.enrollments e
JOIN edusmart.students s on e.mahv = s.mahv
JOIN edusmart.courses c on e.makh = c.makh
WHERE e.ngaydangky >= '2025-06-01'
ORDER BY e.ngaydangky DESC ;

CREATE OR REPLACE VIEW vw_HighRevenuceCourses AS
SELECT
    c.tenkh,
    c.theloai,
    sum(p.sotien) AS TongDoanhThu
FROM edusmart.courses c
JOIN edusmart.enrollments e ON c.makh = e.makh
JOIN edusmart.payments p on e.madk = p.madk
GROUP BY c.makh, c.tenkh, c.theloai
HAVING sum(p.sotien) > 1000000;

CREATE OR REPLACE FUNCTION fn_check_payment_date()
RETURNS TRIGGER AS $$
DECLARE
    v_ngaydangky DATE;
BEGIN
   SELECT ngaydangky INTO v_ngaydangky FROM edusmart.enrollments WHERE madk = NEW.madk;

   IF NEW.ngaytt < v_ngaydangky THEN
       RAISE EXCEPTION 'Lỗi: Ngày thanh toán không thể diễn ra trước ngày đang ký học!';
   END IF;

   RETURN NEW;
END;
    $$ LANGUAGE plpgsql;

CREATE TRIGGER tg_check_payment_date
BEFORE INSERT OR UPDATE ON edusmart.payments
FOR EACH ROW
EXECUTE FUNCTION fn_check_payment_date();

-- 4. Trigger: Cập nhật sĩ số lớp học
CREATE OR REPLACE FUNCTION fn_update_student_count()
    RETURNS TRIGGER AS $$
BEGIN
    UPDATE Courses
    SET SoLuongHV = SoLuongHV + 1
    WHERE MaKH = NEW.MaKH;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tg_update_student_count
    AFTER INSERT ON edusmart.enrollments
    FOR EACH ROW
EXECUTE FUNCTION fn_update_student_count();

-- 5. Procedure: Thêm khóa học mới
CREATE OR REPLACE PROCEDURE sp_add_course(
    p_MaKH VARCHAR(10),
    p_TenKH VARCHAR(100),
    p_TheLoai VARCHAR(50),
    p_HocPhi NUMERIC(12,2)
)
    LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO edusmart.courses (MaKH, TenKH, TheLoai, HocPhi, SoLuongHV)
    VALUES (p_MaKH, p_TenKH, p_TheLoai, p_HocPhi, 0);
END;
$$;

-- 6. Procedure: Chuyển đổi khóa học
CREATE OR REPLACE PROCEDURE sp_switch_course(
    p_MaDK VARCHAR(10),
    p_MaKH_moi VARCHAR(10)
)
    LANGUAGE plpgsql
AS $$
DECLARE
    v_MaKH_cu VARCHAR(10);
BEGIN
    -- Lấy mã khóa học cũ
    SELECT MaKH INTO v_MaKH_cu FROM edusmart.enrollments WHERE MaDK = p_MaDK;

    -- Nếu khóa học mới trùng với khóa học cũ, không làm gì cả
    IF v_MaKH_cu = p_MaKH_moi THEN
        RETURN;
    END IF;

    -- Thực hiện chuyển đổi sang khóa học mới
    UPDATE edusmart.enrollments
    SET MaKH = p_MaKH_moi
    WHERE MaDK = p_MaDK;

    -- Điều chỉnh số lượng học viên
    UPDATE edusmart.courses SET SoLuongHV = SoLuongHV - 1 WHERE MaKH = v_MaKH_cu;
    UPDATE edusmart.courses SET SoLuongHV = SoLuongHV + 1 WHERE MaKH = p_MaKH_moi;
END;
$$;