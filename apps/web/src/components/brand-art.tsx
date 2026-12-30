 
/** Shared art for generated images (share card, app icon). Inline styles only (ImageResponse). */
export function MarkSvg({ size, primary }: { size: number; primary: string }) {
  return (
    <svg width={size} height={size} viewBox="0 0 1024 1024">
      <path d="M347 226A330 330 0 1 0 677 226" fill="none" stroke={primary} strokeWidth="104" strokeLinecap="round" />
      <path d="M430 352Q430 318 460 334L690 480Q718 498 690 516L460 662Q430 678 430 644Z" fill="#ffffff" />
    </svg>
  );
}
