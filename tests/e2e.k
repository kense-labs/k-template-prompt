import std;
import template_prompt from "..";

fn main() {
    var args = template_prompt::PromptArgs { .. };
    assert(template_prompt::bind_slot(args, "role", "engineer"));
    assert(template_prompt::bind_slot(args, "task", "audit"));

    var out = template_prompt::PromptOut { .. };
    assert(template_prompt::render_prompt("You are {{role}}. Do {{task}}.", args, 32, out) == 0);
    assert(out.rendered[..] == "You are engineer. Do audit." && out.slots_filled == 2);

    let rc_m = template_prompt::render_prompt("Need {{missing}}", args, 32, out);
    assert(rc_m == 2 && template_prompt::prompt_diagnostic(rc_m) == "missing_required_slot");

    assert(template_prompt::render_prompt("You are {{role}}. Do {{task}}.", args, 2, out) == 3);

    // Invalid bind_slot, unclosed slot & diagnostic
    assert(!template_prompt::bind_slot(args, "", "x"));
    assert(template_prompt::render_prompt("Hi {{unclosed", args, 32, out) == 1);
    assert(template_prompt::prompt_diagnostic(3) == "token_budget_exceeded");
    print("E2E OK");
}
