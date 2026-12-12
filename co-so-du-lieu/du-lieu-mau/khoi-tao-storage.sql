INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES
('anh-phong','anh-phong',false,5242880,array['image/jpeg','image/png','image/webp']::text[]),
('anh-combo','anh-combo',false,5242880,ARRAY['image/jpeg','image/png','image/webp']::text[]),
('anh-trang-chu','anh-trang-chu',true,5242880,ARRAY['image/jpeg','image/png','image/webp']),
('tep-chat','tep-chat',false,20971520,ARRAY['image/jpeg','image/png','image/webp','application/pdf','text/plain','text/csv','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']),
('anh-don','anh-don',false,5242880,ARRAY['image/jpeg','image/png','image/webp']),
('chung-tu-thu-chi','chung-tu-thu-chi',false,20971520,ARRAY['image/jpeg','image/png','image/webp','application/pdf','text/plain','text/csv','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'])
ON CONFLICT (id) DO NOTHING;
