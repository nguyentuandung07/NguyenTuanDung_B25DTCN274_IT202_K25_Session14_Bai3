-- ============================================================================
-- STORED PROCEDURE: sp_CapPhatThuoc
-- Mục đích: Xử lý cấp phát thuốc với kiểm soát giao dịch
-- ============================================================================

CREATE PROCEDURE sp_CapPhatThuoc
    @MaBenhNhan NVARCHAR(20),
    @MaThuoc NVARCHAR(20),
    @SoLuong INT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @SoLuongTonKho INT;
    DECLARE @DonGia DECIMAL(10, 2);
    
    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Bước 1: Lấy thông tin tồn kho và đơn giá thuốc
        SELECT @SoLuongTonKho = SoLuongTonKho, @DonGia = DonGia
        FROM KhoThuoc
        WHERE MaThuoc = @MaThuoc;
        
        -- Bước 2: Kiểm tra tồn kho
        IF @SoLuongTonKho IS NULL
        BEGIN
            SET @ThongBao = N'Lỗi: Mã thuốc không tồn tại';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        
        IF @SoLuongTonKho < @SoLuong
        BEGIN
            SET @ThongBao = N'Lỗi: Số lượng tồn kho không đủ';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        
        -- Bước 3: Cập nhật kho (trừ số lượng cấp phát)
        UPDATE KhoThuoc
        SET SoLuongTonKho = SoLuongTonKho - @SoLuong
        WHERE MaThuoc = @MaThuoc;
        
        -- Bước 4: Cập nhật công nợ bệnh nhân
        UPDATE BenhNhan
        SET CongNo = CongNo + (@SoLuong * @DonGia)
        WHERE MaBenhNhan = @MaBenhNhan;
        
        -- Bước 5: Ghi nhận lịch sử cấp phát
        INSERT INTO LichSuCapPhat (MaBenhNhan, MaThuoc, SoLuong, DonGia, NgayCapPhat)
        VALUES (@MaBenhNhan, @MaThuoc, @SoLuong, @DonGia, GETDATE());
        
        -- Bước 6: Commit nếu mọi thứ thành công
        COMMIT TRANSACTION;
        SET @ThongBao = N'Đã cấp phát thành công';
        
    END TRY
    BEGIN CATCH
        -- Hoàn tác toàn bộ giao dịch nếu có lỗi
        ROLLBACK TRANSACTION;
        SET @ThongBao = N'Lỗi: ' + ERROR_MESSAGE();
    END CATCH;
END;
GO

-- ============================================================================
-- KIỂM THỬ
-- ============================================================================

-- Trường hợp 1: Cấp phát hợp lệ (Số lượng tồn kho đủ)
DECLARE @Thongbao1 NVARCHAR(200);
EXEC sp_CapPhatThuoc 
    @MaBenhNhan = 'BN001', 
    @MaThuoc = 'TH001', 
    @SoLuong = 5, 
    @ThongBao = @Thongbao1 OUTPUT;
PRINT N'Kết quả: ' + @Thongbao1;

-- Trường hợp 2: Cấp phát vượt quá tồn kho (Chặn + Thông báo lỗi)
DECLARE @Thongbao2 NVARCHAR(200);
EXEC sp_CapPhatThuoc 
    @MaBenhNhan = 'BN002', 
    @MaThuoc = 'TH001', 
    @SoLuong = 100, 
    @ThongBao = @Thongbao2 OUTPUT;
PRINT N'Kết quả: ' + @Thongbao2;