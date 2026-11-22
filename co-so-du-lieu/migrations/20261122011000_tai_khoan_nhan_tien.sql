BEGIN;
CREATE TABLE public.tai_khoan_nhan_tien (
  homestay_id uuid PRIMARY KEY REFERENCES public.homestay(id) ON DELETE CASCADE,
  ngan_hang text NOT NULL CHECK (ngan_hang ~ '^[0-9]{6}$'),
  ten_chu_tai_khoan text NOT NULL CHECK (char_length(ten_chu_tai_khoan) BETWEEN 2 AND 70),
  so_tai_khoan text NOT NULL CHECK (so_tai_khoan ~ '^[0-9]{5,25}$')
);
ALTER TABLE public.tai_khoan_nhan_tien ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.tai_khoan_nhan_tien FROM anon, authenticated;
COMMIT;

