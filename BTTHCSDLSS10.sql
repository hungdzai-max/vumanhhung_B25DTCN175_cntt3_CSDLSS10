create database btth_ss10;
use btth_ss10;

-- tách bảng logs để lưu dữ liệu realtime, tránh ảnh hưởng bảng chính
-- composite index (patient_id, record_time) giúp lấy dữ liệu mới nhất nhanh
-- left join đảm bảo bệnh nhân chưa có dữ liệu vẫn hiển thị
-- coalesce xử lý null thành giá trị mặc định
-- view dùng để hiển thị dashboard, không nên cho phép update trực tiếp
-- tạo bảng patients
create table patients (
    patient_id varchar(5) primary key,
    full_name varchar(100) not null,
    admission_time datetime default current_timestamp
);

-- tạo bảng vitals_logs
create table vitals_logs (
    log_id int auto_increment primary key,
    patient_id varchar(5),
    heart_rate int check (heart_rate > 0),
    blood_pressure varchar(20),
    record_time datetime default current_timestamp,
    foreign key (patient_id) references patients(patient_id)
);

-- tạo composite index để tối ưu truy vấn dữ liệu mới nhất
create index idx_patient_time on vitals_logs(patient_id, record_time);

-- tạo view dashboard
create view er_dashboard_view as
select 
    p.patient_id,
    p.full_name,
    coalesce(v.heart_rate, 'pending') as heart_rate,
    v.blood_pressure,
    v.record_time,
    case 
        when v.heart_rate > 120 or v.heart_rate < 50 then 'critical'
        when v.heart_rate is null then 'pending'
        else 'stable'
    end as urgency_level
from patients p
left join vitals_logs v 
on p.patient_id = v.patient_id
and v.record_time = (
    -- lấy bản ghi mới nhất của từng bệnh nhân
    select max(v2.record_time)
    from vitals_logs v2
    where v2.patient_id = p.patient_id
);

-- kiểm tra view
select * from er_dashboard_view;

-- thử update (thường sẽ bị chặn vì view có join + subquery)
update er_dashboard_view
set heart_rate = 80
where patient_id = 'bn001';

-- kết luận
-- hệ thống chỉ đọc qua view, không cho sửa trực tiếp
-- đảm bảo realtime, nhanh và an toàn dữ liệu