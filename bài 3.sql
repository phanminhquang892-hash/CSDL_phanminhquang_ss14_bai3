/*
phần A: xác định input và output

input:
- p_patient_id int        : mã bệnh nhân
- p_medicine_id int       : mã thuốc
- p_quantity int          : số lượng cấp phát

output:
- p_message varchar(255)  : thông báo trạng thái

loại tham số:
- in  : dùng để nhận dữ liệu đầu vào
- out : dùng để trả về thông báo trạng thái


giải pháp:

sử dụng transaction để đảm bảo:
- hoặc toàn bộ thao tác cùng thành công
- hoặc rollback toàn bộ nếu có lỗi

các bước thực hiện:

bước 1:
kiểm tra số lượng tồn kho

bước 2:
nếu tồn kho không đủ
-> rollback
-> trả về thông báo lỗi

bước 3:
nếu tồn kho đủ
-> trừ số lượng trong kho
-> cộng tiền vào công nợ bệnh nhân

bước 4:
commit transaction
-> trả về thông báo thành công
*/
delimiter //

/* tạo stored procedure cấp phát thuốc */
create procedure DispenseMedicine(
    in p_patient_id int,
    in p_medicine_id int,
    in p_quantity int,
    out p_message varchar(255)
)
begin

    /* khai báo biến */
    declare v_stock int;
    declare v_price decimal(18,2);
    declare v_total decimal(18,2);

    /* nếu có lỗi sql thì rollback */
    declare exit handler for sqlexception
    begin
        rollback;
        set p_message = 'Lỗi hệ thống';
    end;

    /* bắt đầu transaction */
    start transaction;
    
    /* lấy tồn kho và đơn giá thuốc */
    select stock_quantity, price
    into v_stock, v_price
    from Medicines
    where medicine_id = p_medicine_id;

    /* kiểm tra tồn kho */
    if v_stock < p_quantity then
        rollback;
        set p_message = 'Lỗi: Số lượng tồn kho không đủ';
    else
        /* tính tổng tiền */
        set v_total = p_quantity * v_price;

        /* trừ số lượng trong kho */
        update Medicines
        set stock_quantity = stock_quantity - p_quantity
        where medicine_id = p_medicine_id;

        /* cộng tiền vào công nợ bệnh nhân */
        update Patient_Invoices
        set total_due = total_due + v_total
        where patient_id = p_patient_id;

        /* lưu transaction */
        commit;
        set p_message = 'Đã cấp phát thành công';
    end if;
end //
delimiter ;

/* kiểm thử trường hợp hợp lệ */
call DispenseMedicine(1, 1, 2, @message);
select @message;

/* kiểm thử trường hợp vượt tồn kho */
call DispenseMedicine(1, 1, 100, @message);
select @message;
