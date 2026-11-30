import { giamChuyenDong } from "../dung-chung/giao-dien/chuyen-dong";
import { useLayoutEffect } from "react";
const selectors =
  ".kh-cms-hero>div:first-child,.kh-cms-intro>div,.kh-stay-numbers,.kh-showcase-tabs,.kh-showcase-tools,.kh-reviews>header,.kh-review-track,.kh-footer-location,.kh-footer-story,.kh-footer-explore,.kh-footer-connect,.kh-footer-bottom";
const roomFrames =
  ".kh-feature-card, .kh-result-grid article, .kh-room-related article, .kh-cms-cards article, .kh-cms-hero .kh-gallery--noi";

export default function useHieuUngCuon(enabled: boolean, home: boolean, ready: boolean) {
  useLayoutEffect(() => {
    const root = document.querySelector(".kh-site");
    if (!root || !enabled || !ready || giamChuyenDong()) return;
    const native = CSS.supports("animation-timeline: view()");
    const seen = new WeakSet<Element>();
    let order = 0;
    let nextImage = 0;
    let nextRoom = 0;
    let roomQueue = Promise.resolve();
    let active = true;
    const imageAnimations = new Set<Animation>();
    function revealRoom(frame: HTMLElement) {
      const decoded = Promise.all(
        Array.from(frame.querySelectorAll("img"), (img) => img.decode().catch(() => {})),
      );
      roomQueue = roomQueue.then(async () => {
        await decoded;
        if (!active || !root?.contains(frame)) return;
        const now = performance.now();
        const delay = Math.max(0, nextRoom - now);
        nextRoom = now + delay + 145;
        delete frame.dataset.khRoomFrame;
        const animation = frame.animate(
          [
            { opacity: 0, translate: "0 24px" },
            { opacity: 1, translate: "0 0" },
          ],
          { delay, duration: 600, easing: "cubic-bezier(.22,.61,.36,1)", fill: "backwards" },
        );
        imageAnimations.add(animation);
        void animation.finished.then(
          () => imageAnimations.delete(animation),
          () => imageAnimations.delete(animation),
        );
      });
    }
    const observer = new IntersectionObserver(
      (entries) =>
        entries.forEach((e) => {
          if (e.isIntersecting) {
            if (e.target instanceof HTMLElement && e.target.dataset.khRoomFrame === "pending") {
              revealRoom(e.target);
            } else if (e.target instanceof HTMLImageElement) {
              const img = e.target;
              void img
                .decode()
                .then(() => {
                  if (!active || !root.contains(img)) return;
                  const now = performance.now();
                  const delay = Math.max(0, nextImage - now);
                  nextImage = now + delay + 120;
                  img.dataset.khImageReveal = "shown";
                  const opacity = getComputedStyle(img).opacity;
                  const animation = img.animate(
                    [
                      { opacity: 0, translate: "0 14px" },
                      { opacity, translate: "0 0" },
                    ],
                    {
                      delay,
                      duration: 580,
                      easing: "cubic-bezier(.22,.61,.36,1)",
                      fill: "backwards",
                    },
                  );
                  imageAnimations.add(animation);
                  void animation.finished.then(
                    () => imageAnimations.delete(animation),
                    () => imageAnimations.delete(animation),
                  );
                })
                .catch(() => {
                  if (active) delete img.dataset.khImageReveal;
                });
            } else {
              e.target.setAttribute("data-motion-play", "");
            }
            observer.unobserve(e.target);
          }
        }),
      { threshold: 0.06, rootMargin: "0px 0px -8px 0px" },
    );
    const register = (el: Element) => {
      if (seen.has(el) || el.closest(".kh-booking-split, .kh-nav, .kh-login-simple")) return;
      seen.add(el);
      if (el instanceof HTMLElement && el.matches(roomFrames)) {
        if (!el.querySelector("img")) return;
        el.dataset.khRoomFrame = "pending";
        observer.observe(el);
        return;
      }
      if (el instanceof HTMLImageElement) {
        const frame = el.closest(roomFrames);
        if (frame) {
          register(frame);
          return;
        }
        el.dataset.khImageReveal = "pending";
        observer.observe(el);
        return;
      }
      el.setAttribute("data-motion-style", ["rise", "slide", "soft"][order++ % 3]);
      const siblings = el.parentElement?.children;
      const index = siblings ? Array.from(siblings).indexOf(el) : 0;
      (el as HTMLElement).style.setProperty(
        "--motion-delay",
        Math.min(5, Math.max(0, index)) * 110 + "ms",
      );
      if (native && !(el instanceof HTMLImageElement && el.style.transform))
        el.setAttribute("data-scroll-reveal", "");
      else el.setAttribute("data-motion-wait", "");
      const bounds = el.getBoundingClientRect();
      if (bounds.top < innerHeight && bounds.bottom > 0) {
        el.setAttribute("data-motion-play", "");
      }
      observer.observe(el);
    };
    const scan = (node: Element) => {
      const targets = (home ? selectors + ",img," : "img,") + roomFrames;
      if (node.matches(targets)) register(node);
      node.querySelectorAll(targets).forEach(register);
    };
    scan(root);
    const changes = new MutationObserver((records) =>
      records.forEach((r) =>
        r.addedNodes.forEach((n) => {
          if (n instanceof Element) scan(n);
        }),
      ),
    );
    changes.observe(root, { childList: true, subtree: true });
    return () => {
      active = false;
      observer.disconnect();
      changes.disconnect();
      imageAnimations.forEach((animation) => animation.cancel());
      root
        .querySelectorAll<HTMLElement>("[data-kh-room-frame]")
        .forEach((frame) => delete frame.dataset.khRoomFrame);
      root.querySelectorAll<HTMLImageElement>("img[data-kh-image-reveal]").forEach((img) => {
        delete img.dataset.khImageReveal;
      });
      root
        .querySelectorAll("[data-scroll-reveal],[data-motion-wait],[data-section-progress]")
        .forEach((el) => {
          el.removeAttribute("data-scroll-reveal");
          el.removeAttribute("data-section-progress");
          el.removeAttribute("data-motion-wait");
          el.removeAttribute("data-motion-play");
        });
    };
  }, [enabled, home, ready]);
}
