/* eslint-disable @next/next/no-img-element */
/**
 * Phone frame. With an admin screenshot it shows that; without one it draws
 * an original, abstract Onn Player home screen (no third-party artwork).
 */
export function PhoneMockup({ image, alt }: { image?: string | null; alt: string }) {
  return (
    <div className="relative mx-auto w-[260px] sm:w-[290px]" aria-hidden={image ? undefined : true}>
      <div className="absolute -inset-10 -z-10 rounded-full bg-[var(--primary)]/25 blur-3xl" />
      <div className="rounded-[2.6rem] border border-white/10 bg-[#0b0b0b] p-2.5 shadow-2xl shadow-black/60">
        <div className="relative aspect-[9/19.5] overflow-hidden rounded-[2.1rem] bg-[var(--background)]">
          {image ? (
            <img src={image} alt={alt} className="size-full object-cover" />
          ) : (
            <div className="flex size-full flex-col gap-3 p-4 pt-9">
              <div className="flex items-center gap-2">
                <div className="h-6 w-6 rounded bg-white/15" />
                <div className="h-7 flex-1 rounded-lg border border-white/20" />
                <div className="size-7 rounded-full bg-[var(--primary)]/70" />
              </div>
              <div className="relative aspect-[16/10] overflow-hidden rounded-xl bg-gradient-to-br from-[var(--primary)] via-[#5a0a10] to-black">
                <div className="absolute bottom-3 left-3 space-y-1.5">
                  <div className="h-3 w-24 rounded bg-white/90" />
                  <div className="h-2 w-16 rounded bg-white/50" />
                  <div className="mt-2 h-5 w-14 rounded-md bg-[var(--primary)]" />
                </div>
              </div>
              <div className="flex justify-center gap-1">
                <span className="h-1.5 w-4 rounded-full bg-[var(--primary)]" />
                <span className="size-1.5 rounded-full bg-white/30" />
                <span className="size-1.5 rounded-full bg-white/30" />
              </div>
              <div className="flex gap-1.5">
                {["w-10", "w-12", "w-11"].map((w, i) => (
                  <span key={i} className={`h-5 ${w} rounded-md border border-[var(--primary)] ${i === 0 ? "bg-[var(--primary)]" : ""}`} />
                ))}
              </div>
              <div className="h-2.5 w-24 rounded bg-white/80" />
              <div className="grid grid-cols-3 gap-2">
                {[0, 1, 2].map((i) => (
                  <div key={i} className="space-y-1">
                    <div className={`aspect-[2/3] rounded-lg ${["bg-gradient-to-b from-zinc-600 to-zinc-800", "bg-gradient-to-b from-red-900 to-zinc-900", "bg-gradient-to-b from-zinc-500 to-zinc-800"][i]}`} />
                    <div className="h-1.5 w-full rounded bg-white/30" />
                  </div>
                ))}
              </div>
              <div className="h-2.5 w-20 rounded bg-white/80" />
              <div className="grid grid-cols-2 gap-2">
                {[0, 1].map((i) => (
                  <div key={i} className="relative aspect-video overflow-hidden rounded-lg bg-zinc-800">
                    <div className="absolute inset-x-0 bottom-0 h-1 bg-white/20"><div className="h-full w-1/2 bg-[var(--primary)]" /></div>
                  </div>
                ))}
              </div>
              <div className="mt-auto flex justify-around border-t border-white/10 pt-3">
                {[0, 1, 2, 3].map((i) => (
                  <span key={i} className={`size-5 rounded ${i === 0 ? "bg-[var(--primary)]" : "bg-white/25"}`} />
                ))}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
