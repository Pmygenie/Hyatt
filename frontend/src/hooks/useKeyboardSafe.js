/**
 * useKeyboardSafe — CR-0030.
 *
 * Returns dynamic `top` and `maxHeight` CSS values based on
 * window.visualViewport. When the mobile keyboard opens, the
 * visual viewport shrinks — this hook repositions dialogs to
 * stay centered in the visible area above the keyboard.
 *
 * Desktop (no keyboard): returns defaults (centered at 50%).
 */
import { useState, useEffect, useCallback } from "react";

export default function useKeyboardSafe() {
  const [style, setStyle] = useState({ top: "50%", maxHeight: "96vh" });

  const update = useCallback(() => {
    const vv = window.visualViewport;
    if (!vv) return;

    const top = vv.offsetTop + vv.height / 2;
    const maxH = vv.height * 0.94;

    setStyle({
      top: `${top}px`,
      maxHeight: `${maxH}px`,
    });
  }, []);

  useEffect(() => {
    const vv = window.visualViewport;
    if (!vv) return;

    // Initial position
    update();

    vv.addEventListener("resize", update);
    vv.addEventListener("scroll", update);

    return () => {
      vv.removeEventListener("resize", update);
      vv.removeEventListener("scroll", update);
    };
  }, [update]);

  return style;
}
