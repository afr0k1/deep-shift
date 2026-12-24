"""Optional actual window-system smoke test for isolated X11 campaign QA only."""
import ctypes as C
import sys
def setup(lib,name,restype,*args):
    method=getattr(lib,name); method.restype=restype; method.argtypes=list(args); return method
x=C.CDLL("libX11.so.6"); xt=C.CDLL("libXtst.so.6")
d=setup(x,"XOpenDisplay",C.c_void_p,C.c_char_p)(None)
assert d
motion=setup(xt,"XTestFakeMotionEvent",C.c_int,C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_ulong)
button=setup(xt,"XTestFakeButtonEvent",C.c_int,C.c_void_p,C.c_uint,C.c_int,C.c_ulong)
assert motion(d,-1,int(sys.argv[1]),int(sys.argv[2]),0)
assert button(d,1,1,0) and button(d,1,0,45)
setup(x,"XSync",C.c_int,C.c_void_p,C.c_int)(d,0)
setup(x,"XCloseDisplay",C.c_int,C.c_void_p)(d)
