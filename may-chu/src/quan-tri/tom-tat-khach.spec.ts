import { describe, it, expect, vi } from 'vitest';
import { docTomTat, goiTomTat } from './tom-tat-khach.service.js';
const messages = [
  {
    id: 'a',
    cuoc_tro_chuyen_id: 'thread',
    noi_dung: 'Có máy chiếu không? Tôi muốn nhận phòng lúc 14:00.',
  },
];
const summary = {
  cau_hoi: [
    {
      noi_dung: 'Hỏi về máy chiếu',
      nguon: [{ id: 'a', trich_dan: 'Có máy chiếu không?' }],
    },
  ],
  yeu_cau: [
    {
      noi_dung: 'Muốn nhận lúc 14:00',
      nguon: [{ id: 'a', trich_dan: 'nhận phòng lúc 14:00' }],
    },
  ],
};
describe('Tóm tắt hồ sơ khách', () => {
  it('chỉ nhận mục có nguồn đúng, không cho thêm thao tác vào kết quả', () => {
    expect(docTomTat(summary, messages)).toEqual(summary);
    expect(() =>
      docTomTat({ ...summary, thanh_toan: true }, messages),
    ).toThrow();
    expect(() =>
      docTomTat(
        {
          ...summary,
          cau_hoi: [
            {
              ...summary.cau_hoi[0],
              nguon: [{ id: 'khac', trich_dan: 'Có máy chiếu không?' }],
            },
          ],
        },
        messages,
      ),
    ).toThrow();
    expect(() =>
      docTomTat(
        {
          ...summary,
          yeu_cau: [
            {
              noi_dung: 'Đã chuyển tiền',
              nguon: [{ id: 'a', trich_dan: 'đã chuyển tiền' }],
            },
          ],
        },
        messages,
      ),
    ).toThrow();
  });
  it('gọi JSON không có công cụ/thông tin thread, khóa trong header và bỏ thought', async () => {
    const old = process.env.GEMINI_API_KEY,
      oldModel = process.env.GEMINI_MODEL;
    process.env.GEMINI_API_KEY = 'fixture-key';
    process.env.GEMINI_MODEL = 'gemini-3.5-flash-lite';
    try {
      const request = vi.fn(async (url: unknown, init?: RequestInit) => {
        expect(String(url)).not.toContain('fixture-key');
        expect(init?.headers).toMatchObject({
          'x-goog-api-key': 'fixture-key',
        });
        const body = JSON.parse(String(init?.body));
        expect(body.tools).toBeUndefined();
        expect(body.generationConfig.responseMimeType).toBe('application/json');
        expect(body.contents[0].parts[0].text).not.toContain('thread');
        return new Response(
          JSON.stringify({
            candidates: [
              {
                finishReason: 'STOP',
                content: {
                  parts: [
                    { thought: true, text: 'Không được hiển thị' },
                    { text: JSON.stringify(summary) },
                  ],
                },
              },
            ],
          }),
        );
      });
      expect(await goiTomTat(messages, request as typeof fetch)).toEqual(
        summary,
      );
    } finally {
      if (old === undefined) delete process.env.GEMINI_API_KEY;
      else process.env.GEMINI_API_KEY = old;
      if (oldModel === undefined) delete process.env.GEMINI_MODEL;
      else process.env.GEMINI_MODEL = oldModel;
    }
  });
  it('không nhận đầu ra bị cắt hoặc hết quota', async () => {
    const old = process.env.GEMINI_API_KEY;
    process.env.GEMINI_API_KEY = 'fixture-key';
    try {
      await expect(
        goiTomTat(
          messages,
          (async () => new Response('', { status: 429 })) as typeof fetch,
        ),
      ).rejects.toThrow('GIOI_HAN_AI');
      await expect(
        goiTomTat(
          messages,
          (async () =>
            new Response(
              JSON.stringify({ candidates: [{ finishReason: 'MAX_TOKENS' }] }),
            )) as typeof fetch,
        ),
      ).rejects.toThrow();
    } finally {
      if (old === undefined) delete process.env.GEMINI_API_KEY;
      else process.env.GEMINI_API_KEY = old;
    }
  });
});
