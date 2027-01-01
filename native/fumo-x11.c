// Optional X11 child window. Shape masks work without a compositor and
// an empty input region leaves mouse and keyboard routing to Neovide.
#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/extensions/shape.h>
#include <png.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static Display *d;
static Atom pid_atom;
static Window find(Window w, unsigned long pid, int depth) {
  Atom type;
  unsigned long count, left;
  int format;
  unsigned char *data = NULL;
  if (XGetWindowProperty(d, w, pid_atom, 0, 1, False, XA_CARDINAL, &type,
                         &format, &count, &left, &data) == Success &&
      data) {
    int match = count == 1 && format == 32 && *(unsigned long *)data == pid;
    XFree(data);
    if (match) {
      XClassHint hint = {0};
      if (XGetClassHint(d, w, &hint)) {
        int ok = hint.res_class && !strcasecmp(hint.res_class, "neovide");
        XFree(hint.res_class);
        XFree(hint.res_name);
        if (ok)
          return w;
      }
    }
  }
  if (depth == 0)
    return None;
  Window root, parent, *children = NULL, result = None;
  unsigned n;
  if (XQueryTree(d, w, &root, &parent, &children, &n)) {
    while (n && !result)
      result = find(children[--n], pid, depth - 1);
    XFree(children);
  }
  return result;
}
int main(int argc, char **argv) {
  if (argc != 3 || !(d = XOpenDisplay(NULL)))
    return 1;
  int ev, err, major, minor;
  if (!XShapeQueryExtension(d, &ev, &err) ||
      !XShapeQueryVersion(d, &major, &minor) || (major == 1 && minor < 1))
    return 1;
  pid_atom = XInternAtom(d, "_NET_WM_PID", False);
  Window parent = find(DefaultRootWindow(d), strtoul(argv[1], NULL, 10), 3);
  XWindowAttributes attr;
  if (!parent || !XGetWindowAttributes(d, parent, &attr) ||
      (attr.depth != 24 && attr.depth != 32) ||
      attr.visual->red_mask != 0xff0000)
    return 1;
  png_image png = {.version = PNG_IMAGE_VERSION};
  if (!png_image_begin_read_from_file(&png, argv[2]) || png.width != 3072 ||
      png.height != 4032)
    return 1;
  png.format = PNG_FORMAT_RGBA;
  unsigned char *sheet = malloc(PNG_IMAGE_SIZE(png));
  if (!sheet || !png_image_finish_read(&png, NULL, sheet, 0, NULL))
    return 1;
  Window child = XCreateSimpleWindow(d, parent, 0, 0, 192, 192, 0, 0, 0);
  XShapeCombineRectangles(d, child, ShapeInput, 0, 0, NULL, 0, ShapeSet,
                          Unsorted);
  GC gc = XCreateGC(d, child, 0, NULL);
  Pixmap backing = XCreatePixmap(d, child, 192, 192, attr.depth);
  XImage *im = XCreateImage(d, attr.visual, attr.depth, ZPixmap, 0,
                            calloc(192 * 192, 4), 192, 192, 32, 0);
  if (!im || !im->data)
    return 1;
  XSync(d, False);
  puts("ready");
  fflush(stdout);
  int f, r, c, w, h, full, cols, rows;
  while (scanf("%d%d%d%d%d%d%d%d", &f, &r, &c, &w, &h, &full, &cols, &rows) ==
         8) {
    if (!f) {
      XUnmapWindow(d, child);
      XFlush(d);
      continue;
    }
    if (f < 1 || f > 336 || rows <= 0 || cols <= 0 || full <= 0 || w <= 0 ||
        h <= 0 || h > full || !XGetWindowAttributes(d, parent, &attr))
      break;
    int width = attr.width * w / cols, height = attr.height * full / rows;
    int size = width < height ? width : height;
    if (size > 192)
      size = 192;
    if (size < 1)
      break;
    int x = c * attr.width / cols + (width - size) / 2;
    int visible = (size * h + full - 1) / full;
    int y = (r + h) * attr.height / rows - visible;
    int ox = ((f - 1) % 16) * 192, oy = ((f - 1) / 16) * 192;
    char mask[192 * 24] = {0};
    for (int j = 0; j < visible; j++)
      for (int i = 0; i < size; i++) {
        unsigned char *p =
            sheet + 4 * ((oy + j * 192 / size) * 3072 + ox + i * 192 / size);
        if (p[3] < 96)
          continue;
        mask[j * 24 + i / 8] |= 1 << (i % 8);
        XPutPixel(im, i, j, 0xff000000UL | (p[0] << 16) | (p[1] << 8) | p[2]);
      }
    Pixmap shape = XCreateBitmapFromData(d, child, mask, 192, 192);
    XPutImage(d, backing, gc, im, 0, 0, 0, 0, size, visible);
    XSetWindowBackgroundPixmap(d, child, backing);
    XMoveResizeWindow(d, child, x, y, size, visible);
    XShapeCombineMask(d, child, ShapeBounding, 0, 0, shape, ShapeSet);
    XFreePixmap(d, shape);
    XClearWindow(d, child);
    XMapRaised(d, child);
    XFlush(d);
  }
  XDestroyImage(im);
  free(sheet);
  XCloseDisplay(d);
  return 0;
}
