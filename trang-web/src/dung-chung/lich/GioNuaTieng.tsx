import { useEffect, useRef, useState } from "react";

export function TimePicker({
  value,
  onChange,
  minValue,
  firstValue,
  maxValue,
  label,
  placeholder = "Chọn giờ",
}: {
  value: string;
  onChange: (v: string) => void;
  minValue?: string;
  firstValue?: string;
  maxValue?: string;
  label?: string;
  placeholder?: string;
}) {
  const [open, setOpen] = useState(false);
  const pickerRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!open) return;
    const dismiss = (e: PointerEvent) => {
      if (pickerRef.current && !pickerRef.current.contains(e.target as Node)) setOpen(false);
    };
    const escape = (e: KeyboardEvent) => {
      if (e.key === "Escape" && pickerRef.current?.contains(document.activeElement)) {
        e.stopPropagation();
        setOpen(false);
        pickerRef.current.querySelector("button")?.focus();
      }
    };
    document.addEventListener("pointerdown", dismiss);
    document.addEventListener("keydown", escape, true);
    return () => {
      document.removeEventListener("pointerdown", dismiss);
      document.removeEventListener("keydown", escape, true);
    };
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
        aria-label={label || placeholder}
        style={{ minWidth: 94, whiteSpace: "nowrap" }}
      >
        <span aria-hidden="true">◷</span> {value || placeholder}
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
            gridTemplateColumns: "minmax(0, 1fr)",
            minWidth: "100%",
            maxHeight: 230,
            overflow: "auto",
            background: "#fff",
            border: "1px solid #dccae9",
            borderRadius: 9,
            padding: 5,
          }}
        >
          {options
            .filter((t) => (!firstValue || t >= firstValue) && (!maxValue || t <= maxValue) &&
              (!minValue || t >= minValue))
            .map((t) => (
              <button
                type="button"
                key={t}
                className={t === value ? "active" : ""}
                disabled={Boolean(minValue && t <= minValue)}
                style={{ textAlign: "start", whiteSpace: "nowrap" }}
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
