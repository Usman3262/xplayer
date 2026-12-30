 
import { ImageResponse } from "next/og";

import { MarkSvg } from "@/components/brand-art";
import { getSettings } from "@/lib/site";

export const size = { width: 512, height: 512 };
export const contentType = "image/png";

/** Favicon / app icon: the admin's favicon if uploaded, else the Onn mark. */
export default async function Icon() {
  const s = await getSettings();
  if (s.favicon_url) return new ImageResponse(<img src={s.favicon_url} alt="" width={512} height={512} />, size);
  return new ImageResponse(
    (
      <div style={{ width: "100%", height: "100%", display: "flex", alignItems: "center", justifyContent: "center", background: "#000", borderRadius: 112 }}>
        <MarkSvg size={400} primary={s.theme?.primary ?? "#E3121F"} />
      </div>
    ),
    size,
  );
}
