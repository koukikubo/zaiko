import type { ComponentProps, ReactNode } from "react";

const controlClass = "h-12 w-full rounded-lg border border-muted bg-white px-3.5 text-base text-ink disabled:bg-side";

type FieldProps = { id: string; label: string; hint?: string; required?: boolean };

function Field({ id, label, hint, required = true, children }: FieldProps & { children: ReactNode }) {
  return (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={id} className="font-bold">
        {label} {required && <span className="text-sm font-normal text-danger">※必須</span>}
      </label>
      {children}
      {hint && <span id={`${id}-hint`} className="text-sm text-muted">{hint}</span>}
    </div>
  );
}

export function InputField({ label, hint, ...props }: FieldProps & ComponentProps<"input">) {
  return (
    <Field id={props.id} label={label} hint={hint} required={props.required}>
      <input required aria-describedby={hint && `${props.id}-hint`} className={controlClass} {...props} />
    </Field>
  );
}

export function SelectField({ label, hint, ...props }: FieldProps & ComponentProps<"select">) {
  return (
    <Field id={props.id} label={label} hint={hint} required={props.required}>
      <select required aria-describedby={hint && `${props.id}-hint`} className={controlClass} {...props} />
    </Field>
  );
}
