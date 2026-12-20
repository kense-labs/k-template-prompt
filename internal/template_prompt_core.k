namespace template_prompt_core;

import std;

fn estimate_tokens(byte_len: i64) -> i64 {
    return (byte_len + 3) / 4;
}
