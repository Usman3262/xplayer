"use client";

import { ChevronDown, LogOut, UserCog } from "lucide-react";
import Image from "next/image";
import Link, { useLinkStatus } from "next/link";
import { usePathname } from "next/navigation";
import { useState } from "react";

import { signOut } from "@/app/login/actions";
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarGroup,
  SidebarGroupContent,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
  SidebarRail,
} from "@/components/ui/sidebar";
import { NAV } from "@/config/nav";
import { cn } from "@/lib/utils";

type Props = {
  appName: string;
  /** Serialisable list of permission keys (from the server). */
  permissions: string[];
};

/**
 * Floating rounded panel on the black canvas (reference design): quiet icons,
 * the current page as a lavender pill, a small pulse on the link that was just
 * clicked while its page loads (instant feedback, no waiting in silence).
 */
export function AppSidebar({ appName, permissions }: Props) {
  const pathname = usePathname();
  const allowed = new Set(permissions);
  const groups = NAV.map((g) => ({ ...g, items: g.items.filter((i) => allowed.has(i.permission)) })).filter(
    (g) => g.items.length > 0,
  );
  const [closed, setClosed] = useState<ReadonlySet<string>>(new Set());
  const toggle = (label: string) =>
    setClosed((prev) => {
      const next = new Set(prev);
      if (next.has(label)) next.delete(label);
      else next.add(label);
      return next;
    });

  return (
    <Sidebar collapsible="icon" variant="floating" className="border-r-0">
      <SidebarHeader className="px-4 pt-6 pb-3 group-data-[collapsible=icon]:px-2">
        <Link href="/" className="flex items-center gap-3 group-data-[collapsible=icon]:justify-center">
          <span className="flex size-10 shrink-0 items-center justify-center rounded-2xl bg-black ring-1 ring-white/10">
            <Image src="/brand/mark.png" alt="" width={22} height={22} priority />
          </span>
          <span className="truncate text-xl font-semibold tracking-tight group-data-[collapsible=icon]:hidden">
            {appName}
          </span>
        </Link>
      </SidebarHeader>

      <SidebarContent className="no-scrollbar px-2 pb-2">
        {groups.map((group) => {
          const isClosed = closed.has(group.label);
          return (
            <SidebarGroup key={group.label} className="py-1.5">
              <button
                type="button"
                onClick={() => toggle(group.label)}
                className="text-muted-foreground/80 hover:text-foreground flex items-center justify-between px-3 pt-2 pb-1.5 text-[11px] font-medium tracking-[0.12em] uppercase transition-colors duration-(--m-out) group-data-[collapsible=icon]:hidden"
                aria-expanded={!isClosed}
              >
                {group.label}
                <ChevronDown
                  className={cn("size-3.5 transition-transform duration-(--m-panel) ease-(--ease)", isClosed && "-rotate-90")}
                />
              </button>
              {!isClosed ? (
                <SidebarGroupContent>
                  <SidebarMenu className="gap-1">
                    {group.items.map((item) => {
                      const active =
                        item.href === "/"
                          ? pathname === "/"
                          : pathname === item.href || pathname.startsWith(`${item.href}/`);
                      const Icon = item.icon;
                      return (
                        <SidebarMenuItem key={item.href}>
                          {item.ready ? (
                            <SidebarMenuButton
                              isActive={active}
                              tooltip={item.title}
                              render={<Link href={item.href} />}
                              className={cn(
                                "text-muted-foreground h-11 rounded-2xl px-3 hover:bg-white/[0.04] hover:text-foreground [&_svg]:size-[18px]",
                                "data-[active=true]:bg-lavender data-[active=true]:font-medium data-[active=true]:hover:bg-lavender data-[active=true]:text-(--brand-lavender-ink)",
                                "group-data-[collapsible=icon]:size-11! group-data-[collapsible=icon]:p-3!",
                              )}
                            >
                              <Icon />
                              <span>{item.title}</span>
                              <PendingDot />
                            </SidebarMenuButton>
                          ) : (
                            <SidebarMenuButton
                              tooltip={`${item.title} — coming soon`}
                              aria-disabled
                              className="text-muted-foreground/40 h-11 cursor-default rounded-2xl px-3 hover:bg-transparent [&_svg]:size-[18px] group-data-[collapsible=icon]:size-11! group-data-[collapsible=icon]:p-3!"
                            >
                              <Icon />
                              <span>{item.title}</span>
                              <span className="text-muted-foreground/50 ml-auto rounded-full bg-white/[0.04] px-2 py-0.5 text-[10px] tracking-wide uppercase">
                                soon
                              </span>
                            </SidebarMenuButton>
                          )}
                        </SidebarMenuItem>
                      );
                    })}
                  </SidebarMenu>
                </SidebarGroupContent>
              ) : null}
            </SidebarGroup>
          );
        })}
      </SidebarContent>

      <SidebarFooter className="px-2 pb-4">
        <SidebarMenu className="gap-1">
          <SidebarMenuItem>
            <SidebarMenuButton
              tooltip="My account"
              isActive={pathname.startsWith("/account")}
              render={<Link href="/account" />}
              className="text-muted-foreground data-[active=true]:bg-lavender data-[active=true]:text-(--brand-lavender-ink) h-11 rounded-2xl px-3 hover:bg-white/[0.04] hover:text-foreground [&_svg]:size-[18px] group-data-[collapsible=icon]:size-11! group-data-[collapsible=icon]:p-3!"
            >
              <UserCog />
              <span>My account</span>
            </SidebarMenuButton>
          </SidebarMenuItem>
          <SidebarMenuItem>
            <SidebarMenuButton
              tooltip="Sign out"
              onClick={() => void signOut()}
              className="text-muted-foreground h-11 rounded-2xl px-3 hover:bg-white/[0.04] hover:text-foreground [&_svg]:size-[18px] group-data-[collapsible=icon]:size-11! group-data-[collapsible=icon]:p-3!"
            >
              <LogOut />
              <span>Sign out</span>
            </SidebarMenuButton>
          </SidebarMenuItem>
        </SidebarMenu>
      </SidebarFooter>
      <SidebarRail />
    </Sidebar>
  );
}

/** Shown on the clicked link until its page is ready (Next `useLinkStatus`). */
function PendingDot() {
  const { pending } = useLinkStatus();
  return (
    <span
      aria-hidden
      className={cn(
        "ml-auto size-1.5 shrink-0 rounded-full bg-current transition-opacity duration-(--m-in) group-data-[collapsible=icon]:hidden",
        pending ? "animate-pulse opacity-100" : "opacity-0",
      )}
    />
  );
}
