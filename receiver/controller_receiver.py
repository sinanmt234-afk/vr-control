"""Controller Receiver - turns your phone into a virtual gamepad on Windows."""
import asyncio
import json
import queue
import socket
import threading
import tkinter as tk

import websockets
import vgamepad as vg

PORT = 8765
logq = queue.Queue()
state = {"pad": "xbox"}


def log(msg):
    logq.put(msg)


XMAP = {
    "A": vg.XUSB_BUTTON.XUSB_GAMEPAD_A, "B": vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
    "X": vg.XUSB_BUTTON.XUSB_GAMEPAD_X, "Y": vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
    "LB": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER, "RB": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
    "L3": vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_THUMB, "R3": vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_THUMB,
    "BACK": vg.XUSB_BUTTON.XUSB_GAMEPAD_BACK, "START": vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
    "GUIDE": vg.XUSB_BUTTON.XUSB_GAMEPAD_GUIDE,
    "UP": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_UP, "DOWN": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN,
    "LEFT": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_LEFT, "RIGHT": vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_RIGHT,
}
DMAP = {
    "A": vg.DS4_BUTTONS.DS4_BUTTON_CROSS, "B": vg.DS4_BUTTONS.DS4_BUTTON_CIRCLE,
    "X": vg.DS4_BUTTONS.DS4_BUTTON_SQUARE, "Y": vg.DS4_BUTTONS.DS4_BUTTON_TRIANGLE,
    "LB": vg.DS4_BUTTONS.DS4_BUTTON_SHOULDER_LEFT, "RB": vg.DS4_BUTTONS.DS4_BUTTON_SHOULDER_RIGHT,
    "L3": vg.DS4_BUTTONS.DS4_BUTTON_THUMB_LEFT, "R3": vg.DS4_BUTTONS.DS4_BUTTON_THUMB_RIGHT,
    "BACK": vg.DS4_BUTTONS.DS4_BUTTON_SHARE, "START": vg.DS4_BUTTONS.DS4_BUTTON_OPTIONS,
}
DIRS = {(0, 1): "NORTH", (1, 1): "NORTHEAST", (1, 0): "EAST", (1, -1): "SOUTHEAST",
        (0, -1): "SOUTH", (-1, -1): "SOUTHWEST", (-1, 0): "WEST", (-1, 1): "NORTHWEST", (0, 0): "NONE"}


def apply(pad, kind, d):
    a = d.get("a", {})
    on = lambda k: a.get(k, 0) > 0.5
    pad.left_joystick_float(float(d.get("lx", 0)), float(d.get("ly", 0)))
    pad.right_joystick_float(float(d.get("rx", 0)), float(d.get("ry", 0)))
    pad.left_trigger_float(float(a.get("LT", 0)))
    pad.right_trigger_float(float(a.get("RT", 0)))
    if kind == "xbox":
        for k, b in XMAP.items():
            (pad.press_button if on(k) else pad.release_button)(button=b)
    else:
        for k, b in DMAP.items():
            (pad.press_button if on(k) else pad.release_button)(button=b)
        dx = int(on("RIGHT")) - int(on("LEFT"))
        dy = int(on("UP")) - int(on("DOWN"))
        name = "DS4_BUTTON_DPAD_" + DIRS[(dx, dy)]
        pad.directional_pad(direction=getattr(vg.DS4_DPAD_DIRECTIONS, name))
        ps = vg.DS4_SPECIAL_BUTTONS.DS4_SPECIAL_BUTTON_PS
        (pad.press_special_button if on("GUIDE") else pad.release_special_button)(special_button=ps)
    pad.update()


async def handler(ws):
    kind = state["pad"]
    pad = vg.VX360Gamepad() if kind == "xbox" else vg.VDS4Gamepad()
    ip = ws.remote_address[0] if ws.remote_address else "?"
    log(f"Phone connected: {ip}  ({'Xbox 360' if kind == 'xbox' else 'DualShock 4'} pad)")
    try:
        async for msg in ws:
            try:
                apply(pad, kind, json.loads(msg))
            except Exception as e:  # bad packet
                log(f"packet error: {e}")
    finally:
        try:
            pad.reset()
            pad.update()
        except Exception:
            pass
        del pad
        log(f"Phone disconnected: {ip}")


def run_server():
    async def main():
        async with websockets.serve(handler, "0.0.0.0", PORT):
            log(f"Listening on port {PORT}")
            await asyncio.Future()

    try:
        asyncio.run(main())
    except Exception as e:
        log(f"Server error: {e}")


def local_ips():
    ips = []
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("10.255.255.255", 1))
        ips.append(s.getsockname()[0])
        s.close()
    except Exception:
        pass
    try:
        for ip in socket.gethostbyname_ex(socket.gethostname())[2]:
            if ip not in ips and not ip.startswith("127."):
                ips.append(ip)
    except Exception:
        pass
    return ips or ["unknown"]


def main():
    threading.Thread(target=run_server, daemon=True).start()
    bg, fg, dim, red = "#07080B", "#D5DAE3", "#7C8494", "#E11D2E"
    root = tk.Tk()
    root.title("Controller Receiver")
    root.geometry("560x520")
    root.configure(bg=bg)
    tk.Label(root, text="CONTROLLER RECEIVER", font=("Bahnschrift", 24, "bold"), bg=bg, fg=fg).pack(pady=(24, 0))
    tk.Label(root, text="VIRTUAL GAMEPAD FOR WINDOWS", font=("Bahnschrift", 10), bg=bg, fg=dim).pack()
    box = tk.Frame(root, bg="#12141A", highlightbackground="#2A2E3A", highlightthickness=1)
    box.pack(fill="x", padx=28, pady=22)
    tk.Label(box, text="TYPE THIS IP IN THE PHONE APP", font=("Bahnschrift", 9), bg="#12141A", fg=dim).pack(pady=(14, 0))
    for ip in local_ips():
        tk.Label(box, text=ip, font=("Bahnschrift", 26, "bold"), bg="#12141A", fg=fg).pack()
    tk.Label(box, text=f"Port {PORT}  -  PC and phone must be on the same Wi-Fi",
             font=("Segoe UI", 9), bg="#12141A", fg=dim).pack(pady=(0, 14))

    row = tk.Frame(root, bg=bg)
    row.pack()
    tk.Label(row, text="Pad type (applies to next connection):", font=("Segoe UI", 10), bg=bg, fg=dim).pack(side="left")
    var = tk.StringVar(value="xbox")

    def setpad():
        state["pad"] = var.get()

    for txt, val in (("Xbox 360", "xbox"), ("DualShock 4", "ds4")):
        tk.Radiobutton(row, text=txt, value=val, variable=var, command=setpad, bg=bg, fg=fg,
                       selectcolor="#1C1F27", activebackground=bg, activeforeground=fg,
                       font=("Segoe UI", 10)).pack(side="left", padx=8)

    txt = tk.Text(root, height=10, bg="#0E1015", fg=fg, relief="flat", font=("Consolas", 10),
                  highlightbackground="#2A2E3A", highlightthickness=1)
    txt.pack(fill="both", expand=True, padx=28, pady=(14, 24))

    def poll():
        while not logq.empty():
            txt.insert("end", logq.get() + "\n")
            txt.see("end")
        root.after(150, poll)

    poll()
    root.mainloop()


if __name__ == "__main__":
    main()
