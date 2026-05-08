USE RikkeiClinicDB;

-- Phân tích kỹ thuật
-- Số lượng Trigger: * Bạn nên tạo 2 Trigger: Một cái cho BEFORE INSERT và một cái cho BEFORE UPDATE.

-- Tại sao dùng BEFORE? Vì chúng ta cần ngăn chặn hành vi ghi dữ liệu sai trái trước khi nó kịp lưu vào bảng.

-- Thuật toán kiểm tra:
-- Chúng ta cần đếm (COUNT) xem trong bảng Appointments có dòng nào thỏa mãn:

-- Cùng doctor_id với lịch đang định thêm/sửa.

-- Cùng appointment_date với lịch đang định thêm/sửa.

-- Trạng thái khác 'Cancelled' (Xử lý Ngoại lệ 1).

-- Quan trọng nhất: ID của ca khám phải khác với ID đang cập nhật (Xử lý Ngoại lệ 2).

-- Thực thi
delimiter //

create trigger trg_prevent_double_booking_insert
before insert on Appointments
for each row
begin
	declare v_count int;
	
    -- ktra xem bác sĩ đã có lịch chưa
	select count(*) into v_count
    from Appointments
    where doctor.id = new.doctor_id
	  and appointment_date = new.appointment_date
	  and status <> 'Cancelled';
    
    if v_count > 0 then 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
end //

delimiter ;

delimiter // 

create trigger trg_prevent_double_booking_update
before update on Appointments
for each row
begin
	declare v_count int;
    
    if old.doctor_id <> new.doctor_id
	or old.appointment_date <> new.appointment_date
    or (old.status = 'Cancelled' and new.status <> 'Cancelled') then
    
		select count(*) into v_count
		from Appointments
		where doctor_id = new_doctor_id
		  and appointment_date = new.appointment_date
		  and status <> 'Cancelled'
		  and appointment_id <> new.appointment_id;
		
        if v_count > 0 then
			SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
        END IF;
    END IF;
end//

delimiter ;

-- kiểm thử 
-- 1. Lịch mới khung giờ trống -> THÀNH CÔNG
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (201, 1, 101, '2026-07-01 14:00:00', 'Pending');

-- 2. Lịch mới trùng giờ với ca 'Pending' của Dr. Minh (101) -> BỊ CHẶN
-- Giả sử ca 104 (trong dữ liệu mẫu của bạn) đang là 2026-06-10 08:30:00
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (202, 2, 101, '2026-06-10 08:30:00', 'Pending');

-- 3. Lịch mới trùng giờ với ca 'Cancelled' -> THÀNH CÔNG
-- Ca 106 là ca bị hủy lúc 2026-05-02 10:00:00. Ta xếp lịch mới vào đúng giờ đó.
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (203, 3, 101, '2026-05-02 10:00:00', 'Pending');

-- 4. Cập nhật trạng thái ca 201 từ 'Pending' sang 'Completed' -> THÀNH CÔNG
-- (Kiểm tra xem hệ thống có bị "tự húc" chính mình không)
UPDATE Appointments SET status = 'Completed' WHERE appointment_id = 201;

