import { useEffect, useRef, useState } from "react";

export function TimePicker({
  value,
  onChange,
  minValue,
  label,
}: {
  value: string;
  onChange: (v: string) => void;
  minValue?: string;
  label?: string;
}) {
  const [open, setOpen] = useState(false);
  const pickerRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!open) return;
    const dismiss = (e: PointerEvent) => {
      if (pickerRef.current && !pickerRef.current.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener("pointerdown", dismiss);
    return () => document.removeEventListener("pointerdown", dismiss);
  }, [open]);
  const options = Array.from(
    { length: 48 },
    (_, i) => String(Math.floor(i / 2)).padStart(2, "0") + ":" + (i % 2 ? "30" : "00"),
  );
  return (
    <div ref={pickerRef} className="lp-time-control" style={{ position: "relative" }}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        aria-expanded={open}
        aria-label={label}
      >
        ◷ {value || "Chọn giờ"}
      </button>
      {open && (
        <div
          className="lp-time-options"
          style={{
            position: "absolute",
            zIndex: 13000,
            top: "100%",
            left: 0,
            display: "grid",
            gridTemplateColumns: "repeat(3, max-content)",
            maxHeight: 230,
            overflow: "auto",
            background: "#fff",
            border: "1px solid #dccae9",
            borderRadius: 9,
            padding: 5,
          }}
        >
          {options
            .filter((t) => !minValue || t > minValue)
            .map((t) => (
              <button
                type="button"
                key={t}
                className={t === value ? "active" : ""}
                onClick={() => {
                  onChange(t);
                  setOpen(false);
                }}
              >
                {t}
              </button>
            ))}
        </div>
      )}
    </div>
  );
}
