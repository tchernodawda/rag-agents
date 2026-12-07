"""The port for a notebook's Gradio demo. The lab serves ports 7860-7869 at /7860/ through /7869/."""
import socket

DEMO_PORTS = range(7860, 7870)


def free_demo_port():
    """The first demo port that nothing listens on. Demos still running in other notebooks keep theirs."""
    for port in DEMO_PORTS:
        with socket.socket() as probe:
            if probe.connect_ex(("127.0.0.1", port)) != 0:
                return port
    raise RuntimeError("Demos are running on every port from 7860 to 7869. Run demo.close() in another "
                       "notebook, or shut down its kernel, and run this cell again.")
