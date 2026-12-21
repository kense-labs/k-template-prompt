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

inline fn prompt_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "unclosed_slot"; }
    if rc == 2 { return "missing_required_slot"; }
    return "token_budget_exceeded";
}

inline fn estimate_tokens(byte_len: i64) -> i64 {
    return if byte_len <= 0 { 0 } else { (byte_len + 3) / 4 };
}

inline fn clear_slots(args: PromptArgs&) {
    args.count = 0;
}

inline fn has_slot(args: PromptArgs&, name: const u8[:]) -> bool {
    for i in args.count {
        if args.slots[(i) & 7].name[..] == name { return true; }
    }
    return false;
}

inline fn bind_slot(args: PromptArgs&, name: const u8[:], val: const u8[:]) -> bool {
    if name.len == 0 || name.len > 31 || val.len > 63 {
        return false;
    }
    for i in args.count {
        if args.slots[(i) & 7].name[..] == name {
            args.slots[(i) & 7].value = val;
            return true;
        }
    }
    if args.count >= 8 {
        return false;
    }
    args.slots[(args.count) & 7] = Slot { name: name, value: val };
    args.count += 1;
    return true;
}

inline fn find_close2(s: const u8[:], from: i64) -> i64 {
    var i = from;
    let n = s.len - 1;
    while i < n {
        if s[i] == 125 && s[i + 1] == 125 { return i - from; }
        i += 1;
    }
    return -1;
}

inline fn append_lim(buf: u8[..255]&, s: const u8[:]) -> bool {
    if buf.len + s.len > 255 { return false; }
    for i in s.len { buf.push(s[i]); }
    return true;
}

fn count_slots(tpl: const u8[:]) -> i64 {
    var count: i64 = 0;
    var p: i64 = 0;
    while p < tpl.len {
        if p + 1 < tpl.len && tpl[p] == '{' && tpl[p + 1] == '{' {
            let rel = find_close2(tpl, p + 2);
            if rel <= 0 { return -1; }
            count += 1;
            p = p + 4 + rel;
            continue;
        }
        p += 1;
    }
    return count;
}

fn render_prompt(tpl: const u8[:], args: PromptArgs&, max_tokens: i64, out: PromptOut&) -> i64 {
    out.rendered = "";
    out.est_tokens = 0;
    out.slots_filled = 0;
    var buf:    u8[..255] = "";
    var filled: i64       = 0;
    var p:      i64       = 0;

    while p < tpl.len {
        if p + 1 < tpl.len && tpl[p] == '{' && tpl[p + 1] == '{' {
            let rel = find_close2(tpl, p + 2);
            if rel <= 0 { return 1; }
            let raw = trim(tpl[p + 2..p + 2 + rel]);
            p = p + 4 + rel;
            let name_part, def_val, has_def = split_once(raw, '|');
            let name = if has_def { trim(name_part) } else { raw };
            var bound = false;
            for i in args.count {
                if args.slots[(i) & 7].name[..] == name {
                    if !append_lim(buf, args.slots[(i) & 7].value[..]) { return 3; }
                    bound = true;
                    filled += 1;
                    break;
                }
            }
            if !bound {
                if has_def {
                    if !append_lim(buf, def_val) { return 3; }
                    filled += 1;
                } else {
                    return 2;
                }
            }
            continue;
        }
        if buf.len >= 255 { return 3; }
        buf.push(tpl[p]);
        p += 1;
    }
    let toks = estimate_tokens(buf.len);
    if toks > max_tokens {
        return 3;
    }
    out.rendered = buf[..];
    out.est_tokens = toks;
    out.slots_filled = filled;
    return 0;
}
