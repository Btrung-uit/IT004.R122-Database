----------------------------------------------------------------------
-------------------------------LAB - 5--------------------------------
-------------BT Quản Lý Bán Hàng: Phần I, Câu 11 - 15-----------------
----------------------------------------------------------------------

USE QuanLyBanHang
GO

-- Câu 11. Ngày mua hàng (NGHD) của một khách hàng thành viên sẽ lớn hơn hoặc bằng ngày khách hàng đó đăng ký thành viên (NGDK).
-- Tạo TRIGGER trên bảng HOADON
CREATE TRIGGER TRG_HOADON_NGAYMUA
ON HOADON
AFTER INSERT, UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM inserted AS i
		JOIN KHACHHANG AS kh
		ON i.MAKH = kh.MAKH
		WHERE i.NGHD < kh.NGDK
	)
	BEGIN
		PRINT N'Ngày mua hàng không hợp lệ.';
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Tạo TRIGGER trên bảng KHACHHANG
CREATE TRIGGER TRG_KHACHHANG_NGDK
ON KHACHHANG
AFTER UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM inserted AS i
		JOIN HOADON AS hd
		ON i.MAKH = hd.MAKH
		WHERE hd.NGHD < i.NGDK
	)
	BEGIN
		PRINT N'Ngày đăng kí không hợp lệ.'
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Câu 12. Ngày bán hàng (NGHD) của một nhân viên phải lớn hơn hoặc bằng ngày nhân viên đó vào làm.
-- Tạo TRIGGER trên bảng HOADON
CREATE TRIGGER TRG_HOADON_NGAYBAN
ON HOADON
AFTER INSERT, UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM inserted AS i
		JOIN NHANVIEN AS nv
		ON i.MANV = nv.MANV
		WHERE i.NGHD < nv.NGVL
	)
	BEGIN
		PRINT N'Ngày bán hàng không hợp lệ.';
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Tạo TRIGGER trên bảng NHANVIEN
CREATE TRIGGER TRG_NHANVIEN_NGAYBAN
ON NHANVIEN
AFTER UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM inserted AS i
		JOIN HOADON AS hd
		ON i.MANV = hd.MANV
		WHERE hd.NGHD < i.NGVL
	)
	BEGIN
		PRINT N'Ngày vào làm không hợp lệ.';
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Câu 13. Mỗi một hóa đơn phải có ít nhất một chi tiết hóa đơn.
-- Tạo TRIGGER trên bảng HOADON

-- Không dùng AFTER INSERT trên HOADON vì mâu thuẫn với rằng buộc khóa ngoại của CTHD.
-- Việc thêm hóa đơn và chi tiết hóa cần được kiểm soát trên một Transaction.
CREATE TRIGGER TRG_HOADON_CTHD
ON HOADON
AFTER UPDATE
AS
BEGIN
	IF UPDATE (SOHD)
	BEGIN
		IF EXISTS (
			SELECT *
			FROM inserted AS i
			WHERE NOT EXISTS (
				SELECT *
				FROM CTHD AS ct
				WHERE i.SOHD = ct.SOHD
			)
		)
		BEGIN
			PRINT N'Mỗi hóa đơn phải có ít nhất một chi tiết hóa đơn.';
			ROLLBACK TRAN;
			RETURN;
		END
	END
END

-- Tạo TRIGGER trên bảng CTHD
CREATE TRIGGER TRG_CTHD_HOADON
ON CTHD
AFTER DELETE, UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM deleted AS d
		JOIN HOADON AS hd
		ON d.SOHD = hd.SOHD
		WHERE NOT EXISTS (
			SELECT *
			FROM CTHD AS ct
			WHERE ct.SOHD = d.SOHD
		)

	)
	BEGIN
		PRINT N'Mỗi hóa đơn phải có ít nhất một chi tiết hóa đơn.';
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Câu 14. Trị giá của một hóa đơn là tổng thành tiền (số lượng*đơn giá) của các chi tiết thuộc hóa đơn đó. 
-- Kiểm tra trị giá trên bảng hóa đơn
CREATE TRIGGER TRG_HOADON_TRIGIA
ON HOADON
AFTER INSERT, UPDATE
AS
BEGIN
	IF EXISTS (
		SELECT *
		FROM inserted AS i
		WHERE i.TRIGIA IS NULL
		OR i.TRIGIA <> (
			SELECT ISNULL(SUM(ct.SL * sp.GIA), 0)
			FROM CTHD AS ct
			JOIN SANPHAM AS sp
			ON ct.MASP = sp.MASP
			WHERE ct.SOHD = i.SOHD
		)
	)
	BEGIN
		PRINT N'Trị giá hóa đơn không hợp lệ.';
		ROLLBACK TRAN;
		RETURN;
	END
END

-- Tự động cập nhật trị giá khi CTHD thay đổi
CREATE TRIGGER TRG_CTHD_TRIGIA
ON CTHD
AFTER INSERT, DELETE, UPDATE
AS
BEGIN
	UPDATE HOADON
	SET TRIGIA = (
		SELECT ISNULL(SUM(ct.SL * sp.GIA), 0)
		FROM CTHD AS ct
		JOIN SANPHAM AS sp
		ON ct.MASP = sp.MASP
		WHERE ct.SOHD = HOADON.SOHD
	)
	WHERE SOHD IN (
		SELECT SOHD FROM inserted
		UNION
		SELECT SOHD FROM deleted
	);
END

-- Tự động cập nhật trị giá khi giá sản phẩm thay đổi
CREATE TRIGGER TRG_SANPHAM_TRIGIA
ON SANPHAM
AFTER UPDATE
AS
BEGIN
	IF UPDATE(GIA)
	BEGIN
		UPDATE HOADON
		SET TRIGIA = (
			SELECT ISNULL(SUM(ct.SL * sp.GIA), 0)
			FROM CTHD AS ct
			JOIN SANPHAM AS sp
			ON ct.MASP = sp.MASP
			WHERE ct.SOHD = HOADON.SOHD
		)
		WHERE SOHD IN (
			SELECT ct.SOHD
			FROM CTHD AS ct
			JOIN inserted AS i
			ON ct.MASP = i.MASP
		);
	END
END

-- Câu 15. Doanh số của một khách hàng là tổng trị giá các hóa đơn mà khách hàng thành viên đó đã mua. 
-- Kiểm tra doanh số trên bảng KHACHHANG
CREATE TRIGGER TRG_KHACHHANG_DOANHSO
ON KHACHHANG
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT *
        FROM inserted AS i
        WHERE i.DOANHSO IS NULL
        OR i.DOANHSO <> (
            SELECT ISNULL(SUM(hd.TRIGIA), 0)
            FROM HOADON AS hd
            WHERE hd.MAKH = i.MAKH
        )
    )
    BEGIN
        PRINT N'Doanh số khách hàng không hợp lệ.';
        ROLLBACK TRAN;
        RETURN;
    END
END

-- Tự động cập nhật doanh số khi HOADON thay đổi
CREATE TRIGGER TRG_HOADON_DOANHSO
ON HOADON
AFTER INSERT, DELETE, UPDATE
AS
BEGIN
    UPDATE KHACHHANG
    SET DOANHSO = (
        SELECT ISNULL(SUM(hd.TRIGIA), 0)
        FROM HOADON AS hd
        WHERE hd.MAKH = KHACHHANG.MAKH
    )
    WHERE MAKH IN (
        SELECT MAKH FROM inserted
        UNION
        SELECT MAKH FROM deleted
    );
END

