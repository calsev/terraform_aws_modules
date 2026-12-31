"""Let an interrupted Terraform command save its state before the script stops.

On Ctrl-C, subprocess.run can kill its child after only 0.25 s, before Terraform has
saved its state and released the state lock. `run_terraform` keeps Terraform in this
script's process group, where the terminal's Ctrl-C reaches it directly. If Python
handles SIGINT before the child exists, the runner cancels the launch. During native
subprocess launch, SIGINT can stay pending until after the fork, so Terraform can
still start. Once the child exists, the runner waits for it to exit before raising
KeyboardInterrupt.

tf_lock.py, tf_move.py, plan.py and s3_import.py run Terraform through it.
"""

import os
import signal
import sys
import threading
from collections.abc import Callable
from contextlib import suppress
from types import FrameType
from typing import ParamSpec, TypeVar

P = ParamSpec("P")
T = TypeVar("T")


def warn_waiting_for_terraform() -> None:
    # Ctrl-C may have also stopped the reader of stderr, as in `2>&1 | tee`.
    with suppress(OSError):
        print(
            "\nCtrl-C: waiting for the running command to stop. Pressing Ctrl-C again"
            " can make Terraform quit without saving its state.",
            file=sys.stderr,
            flush=True,
        )


def has_child_process() -> bool:
    # os.waitid is on Linux and, from Python 3.13, on macOS. These scripts run in the
    # Terraform venv, which uses Python 3.14.
    # WNOWAIT leaves any exited child for subprocess to reap.
    try:
        os.waitid(os.P_ALL, 0, os.WEXITED | os.WNOHANG | os.WNOWAIT)
    except ChildProcessError:
        return False
    return True


def run_terraform(run: Callable[P, T], /, *args: P.args, **kwargs: P.kwargs) -> T:
    """Defer KeyboardInterrupt until the Terraform command in our group exits."""
    if (
        threading.current_thread() is not threading.main_thread()
        or signal.getsignal(signal.SIGINT) is not signal.default_int_handler
    ):
        return run(*args, **kwargs)

    interrupted = False

    def defer_interrupt(_signum: int, _frame: FrameType | None) -> None:
        nonlocal interrupted
        if not has_child_process():
            # The child check reflects when Python handles SIGINT. A signal pending
            # in the parent before the fork can be handled after the child exists.
            raise KeyboardInterrupt
        # The terminal sends SIGINT directly to any Terraform already in the group.
        # Returning lets subprocess.run keep waiting and draining any pipes, including
        # on a second Ctrl-C.
        if not interrupted:
            interrupted = True
            warn_waiting_for_terraform()

    previous = signal.signal(signal.SIGINT, defer_interrupt)
    try:
        return run(*args, **kwargs)
    except Exception as error:
        if interrupted:
            # The KeyboardInterrupt raised below replaces this error, and a capturing
            # runner's error holds Terraform's stderr, such as a state-save failure or
            # the lock ID that force-unlock needs. Show it first.
            with suppress(OSError):
                print(error, file=sys.stderr, flush=True)
        raise
    finally:
        signal.signal(signal.SIGINT, previous)
        if interrupted:
            # The capturing runner may have rejected Terraform's interrupted exit
            # status or stderr. Callers must stop even if they normally catch that.
            raise KeyboardInterrupt from None
