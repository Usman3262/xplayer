import { type NextRequest, NextResponse } from "next/server";

/**
 * download.<domain> → the Download page (same app, one deployment).
 * Assets, images and SEO files pass through unchanged.
 */
export function proxy(request: NextRequest) {
  const host = request.headers.get("host") ?? "";
  if (host.startsWith("download.") && request.nextUrl.pathname === "/") {
    return NextResponse.rewrite(new URL("/download", request.url));
  }
  return NextResponse.next();
}

export const config = { matcher: ["/"] };
