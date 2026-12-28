import Link from "next/link";
import type { ComponentProps } from "react";
import { cn } from "@/lib/utils";
import { buttonVariants } from "./button";

type Props = ComponentProps<typeof Link> & { variant?: "default" | "outline" };

export function ButtonLink({ className, variant, ...props }: Props) {
  return <Link className={cn(buttonVariants({ variant }), className)} {...props} />;
}
