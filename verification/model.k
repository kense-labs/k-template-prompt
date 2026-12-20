import std;
import template_prompt from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    var idx: i64 = 0;
    for bind_a in 2 {
        for bind_b in 2 {
            for closed in 2 {
                for bud_ok in 2 {
                    var args = template_prompt::PromptArgs { .. };
                    if bind_a == 1 { assert(template_prompt::bind_slot(args, "a", "hi")); }
                    if bind_b == 1 { assert(template_prompt::bind_slot(args, "b", "go")); }
                    let tpl = if closed == 1 { "{{a}}:{{b}}" } else { "{{a}}:{{b" };
                    let bud = if bud_ok == 1 { 8 } else { 1 }; // "hi:go" = 5 bytes => 2 tokens
                    let expected = bind_a == 1 && bind_b == 1 && closed == 1 && bud_ok == 1;
                    var out = template_prompt::PromptOut { .. };
                    let rc = template_prompt::render_prompt(tpl, args, bud, out);
                    let actual = rc == 0;
                    let post = if expected {
                        out.rendered[..] == "hi:go" && out.slots_filled == 2 && out.est_tokens == 2
                    } else {
                        out.slots_filled == 0 && rc != 0
                    };
                    law(idx, expected, actual, post);
                    idx += 1;
                }
            }
        }
    }
}
