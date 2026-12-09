from kittens.tui.handler import result_handler


def main(args: list[str]) -> None:
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss) -> None:
    window = boss.window_id_map.get(target_window_id)
    if window is None or len(args) != 2:
        return

    muted = window.user_vars.get("kitty_prefix_disabled") == "1"
    if args[1] == "leader":
        if muted:
            window.write_to_child(b"\x06")
            return
        # Run the config update synchronously: an asynchronous load-config
        # can clear the keyboard mode after push_keyboard_mode has run.
        boss.call_remote_control(window, ("load-config", "--override", "tab_bar_min_tabs=1"))
        boss.push_keyboard_mode("kitty_leader")
    elif args[1] == "enter":
        if muted:
            # CSI-u preserves Shift through tmux and SSH on Linux and macOS.
            window.write_to_child(b"\x1b[102;6u")
        else:
            window.set_user_var("kitty_prefix_disabled", "1")
    elif args[1] == "reset" and muted:
        window.set_user_var("kitty_prefix_disabled", None)
        # The first active tmux layer must consume this. Keep at least one
        # active tmux on the current path; do not mute the whole chain.
        window.write_to_child(b"\x1b[102;7u")
