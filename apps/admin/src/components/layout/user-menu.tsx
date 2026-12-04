"use client";

import { ChevronDown, LogOut, UserCog } from "lucide-react";
import Link from "next/link";

import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuGroup,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";

import { signOut } from "@/app/login/actions";

/** Profile chip (avatar, name, role) like the reference top bar. */
export function UserMenu({ email, roleSummary }: { email: string; roleSummary: string }) {
  const name = email.split("@")[0] || email;
  const initials = (name[0] ?? "?").toUpperCase();
  return (
    <DropdownMenu>
      <DropdownMenuTrigger className="group flex items-center gap-3 rounded-2xl py-1.5 pr-1.5 pl-3 transition-colors duration-(--m-out) outline-none hover:bg-white/[0.04] hover:duration-(--m-in)">
        <span className="hidden flex-col items-end leading-tight sm:flex">
          <span className="max-w-40 truncate text-sm font-medium">{name}</span>
          <span className="text-muted-foreground text-xs">{roleSummary}</span>
        </span>
        <Avatar className="size-11 rounded-full ring-2 ring-(--brand-lavender) ring-offset-2 ring-offset-(--background)">
          <AvatarFallback className="bg-brand-gradient rounded-full text-sm font-semibold text-white">{initials}</AvatarFallback>
        </Avatar>
        <ChevronDown className="text-muted-foreground size-4 transition-transform duration-(--m-panel) group-aria-expanded:rotate-180" />
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-60">
        <DropdownMenuGroup>
          <DropdownMenuLabel className="space-y-0.5">
            <span className="block truncate text-sm">{email}</span>
            <span className="text-muted-foreground block text-xs font-normal">{roleSummary}</span>
          </DropdownMenuLabel>
        </DropdownMenuGroup>
        <DropdownMenuSeparator />
        <DropdownMenuItem render={<Link href="/account" />}>
          <UserCog />
          My account
        </DropdownMenuItem>
        <DropdownMenuItem onClick={() => void signOut()}>
          <LogOut />
          Sign out
        </DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
