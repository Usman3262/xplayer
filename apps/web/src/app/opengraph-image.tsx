 
import { ImageResponse } from "next/og";

import { MarkSvg } from "@/components/brand-art";
import { getSettings } from "@/lib/site";

export const alt = "Onn Player";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

/** Share card: the admin's OG image if uploaded, else name + tagline on the brand colours. */
export default async function OgImage() {
  const s = await getSettings();
  const primary = s.theme?.primary ?? "#E3121F";
  if (s.og_image_url) {
    return new ImageResponse(<img src={s.og_image_url} alt="" width={1200} height={630} style={{ objectFit: "cover" }} />, size);
  }
  return new ImageResponse(
    (
      <div style={{ width: "100%", height: "100%", display: "flex", alignItems: "center", gap: 56, padding: 90, background: `linear-gradient(160deg, #000000 45%, ${primary}66)`, color: "#fff" }}>
        <MarkSvg size={260} primary={primary} />
        <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
          <div style={{ fontSize: 84, fontWeight: 800, letterSpacing: -2 }}>{s.site_name}</div>
          <div style={{ fontSize: 40, color: "#cfcfcf", maxWidth: 680 }}>{s.tagline ?? "IPTV player"}</div>
        </div>
      </div>
    ),
    size,
  );
}
