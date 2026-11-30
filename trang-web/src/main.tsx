import React, { lazy, Suspense } from "react";
import { createRoot } from "react-dom/client";
const App = lazy(() => import("./khach/App.js"));
const QuanTri = lazy(() => import("./quan-tri/QuanTri.js"));
import "./dung-chung/giao-dien/style.css";
import "./quan-tri/giao-dien/bang-du-lieu.css";
import "./dung-chung/giao-dien/nen-chung.css";
import "./quan-tri/giao-dien/bo-cuc-quan-tri.css";
import "./quan-tri/giao-dien/bo-cuc-de-doc.css";
import "./dung-chung/giao-dien/he-thong-giao-dien.css";
const laQuanTri =
  window.location.pathname === "/quan-tri" || window.location.pathname.startsWith("/quan-tri/");
createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <Suspense
      fallback={
        <div role="status" style={{ padding: 32, textAlign: "center", color: "#9273aa" }}>
          Đang chuẩn bị không gian của bạn…
        </div>
      }
    >
      {laQuanTri ? <QuanTri /> : <App />}
    </Suspense>
  </React.StrictMode>,
);
