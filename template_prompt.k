namespace template_prompt;

import std;
import .internal.template_prompt_core;

struct Slot {
    name:  u8[..31] = "",
    value: u8[..63] = "",
}

struct PromptArgs {
    slots: Slot[8] = [Slot { .. }; 8],
    count: i64     = 0,
}

struct PromptOut {
    rendered:     u8[..255] = "",
    est_tokens:   i64       = 0,
    slots_filled: i64       = 0,
}

fn prompt_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "unclosed_slot"; }
    if rc == 2 { return "missing_required_slot"; }
    return "token_budget_exceeded";
}

fn bind_slot(args: PromptArgs&, name: const u8[:], val: const u8[:]) -> bool {
    if args.count >= 8 || name.len == 0 || name.len > 31 || val.len > 63 {
        return false;
    }
    args.slots[(args.count) & 7] = Slot { name: name, value: val };
    args.count += 1;
    return true;
}

fn render_prompt(tpl: const u8[:], args: PromptArgs&, max_tokens: i64, out: PromptOut&) -> i64 {
    out = PromptOut { .. };
    var buf:    u8[>..] = [];
    var filled: i64     = 0;
    var p:      i64     = 0;

    while p < tpl.len {
        if starts_with(template_prompt_core::_k_sub(tpl[..], p, tpl.len), "{{") {
            let rel = template_prompt_core::_k_find2(template_prompt_core::_k_sub(tpl[..], p + 2, tpl.len), 125, 125);
            if rel <= 0 {
                return 1;
            }
            let name = trim(template_prompt_core::_k_sub(tpl[..], p + 2, p + 2 + rel));
            p = p + 4 + rel;
            var bound = false;
            for i in args.count {
                if args.slots[(i) & 7].name[..] == name {
                    buf.append(args.slots[(i) & 7].value[..]);
                    bound = true;
                    filled += 1;
                    break;
                }
            }
            if !bound {
                return 2;
            }
        } else {
            buf.push(template_prompt_core::_k_at(tpl[..], p));
            p += 1;
        }
        if buf.len > 255 {
            return 3;
        }
    }
    let toks = template_prompt_core::estimate_tokens(buf.len);
    if toks > max_tokens {
        return 3;
    }
    out = PromptOut { rendered: buf[..], est_tokens: toks, slots_filled: filled };
    return 0;
}
