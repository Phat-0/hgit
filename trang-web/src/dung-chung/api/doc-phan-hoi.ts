export async function docPhanHoi(r: Response, loi: string, choPhepRong = false) {
  const raw = (await r.text()).trim();
  let data;
  if (raw) {
    try {
      data = JSON.parse(raw);
    } catch {
      throw Error(`${loi} (HTTP ${r.status})`);
    }
  }
  if (!r.ok) {
    const message = data?.message;
    throw Error((Array.isArray(message) ? message.join(", ") : message)
      || `${loi} (HTTP ${r.status})`);
  }
  if (!raw && !choPhepRong) throw Error(`${loi}: máy chủ trả phản hồi rỗng.`);
  return data;
}
