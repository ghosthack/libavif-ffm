# Third-party notices

The `libavif-ffm-natives` classifier jars contain one shared libavif library
built from unmodified upstream source. Its codec and color-conversion
dependencies are statically linked so applications only load one project
library. Exact versions and build options are recorded in each jar's
`BUILD-INFO.txt`.

## libavif

libavif (https://github.com/AOMediaCodec/libavif) is licensed under the
BSD 2-Clause License. Its license ships as `LICENSE.libavif`.

## dav1d

dav1d (https://code.videolan.org/videolan/dav1d), the preferred AV1 decoder,
is licensed under the BSD 2-Clause License. Its license ships as
`LICENSE.dav1d`.

## libaom

libaom (https://aomedia.googlesource.com/aom/), used for AV1 encoding, is
licensed under the BSD 2-Clause License. Its license ships as `LICENSE.aom`.

## libyuv

libyuv (https://chromium.googlesource.com/libyuv/libyuv), used for accelerated
RGB/YUV conversion, is licensed under the BSD 3-Clause License. Its license
ships as `LICENSE.libyuv`.

The Java binding and loader code contains no source from these libraries and
is MIT licensed (see `LICENSE`).
