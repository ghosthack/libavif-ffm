package io.github.ghosthack.libavifffm;

import io.github.ghosthack.libavifffm.libavif.LibAvif;
import io.github.ghosthack.libavifffm.libavif.avifEncoder;
import io.github.ghosthack.libavifffm.libavif.avifRGBImage;
import io.github.ghosthack.libavifffm.libavif.avifRWData;
import org.junit.jupiter.api.Test;

import java.lang.foreign.Arena;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.ValueLayout;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class LibAvifSmokeTest {
    @Test
    void encodesWithAomAndDecodesWithDav1d() {
        assertEquals("1.4.2", LibAvif.avifVersion().getString(0));

        try (Arena arena = Arena.ofConfined()) {
            MemorySegment versions = arena.allocate(256);
            LibAvif.avifCodecVersions(versions);
            String codecVersions = versions.getString(0);
            assertTrue(codecVersions.contains("dav1d [dec]:"), codecVersions);
            assertTrue(codecVersions.contains("aom [enc]:"), codecVersions);

            MemorySegment automaticDecoder = LibAvif.avifCodecName(
                    LibAvif.AVIF_CODEC_CHOICE_AUTO(), LibAvif.AVIF_CODEC_FLAG_CAN_DECODE());
            assertEquals("dav1d", automaticDecoder.getString(0));

            MemorySegment image = LibAvif.avifImageCreate(2, 2, 8, LibAvif.AVIF_PIXEL_FORMAT_YUV444());
            assertTrue(image.address() != 0);
            MemorySegment encoder = MemorySegment.NULL;
            MemorySegment decoder = MemorySegment.NULL;
            MemorySegment decoded = MemorySegment.NULL;
            MemorySegment sourceRgb = arena.allocate(avifRGBImage.layout());
            MemorySegment decodedRgb = arena.allocate(avifRGBImage.layout());
            MemorySegment output = arena.allocate(avifRWData.layout());
            boolean sourcePixelsAllocated = false;
            boolean decodedPixelsAllocated = false;

            try {
                LibAvif.avifRGBImageSetDefaults(sourceRgb, image);
                avifRGBImage.format(sourceRgb, LibAvif.AVIF_RGB_FORMAT_RGBA());
                assertOk(LibAvif.avifRGBImageAllocatePixels(sourceRgb));
                sourcePixelsAllocated = true;

                byte[] rgba = {
                        (byte) 255, 0, 0, (byte) 255,
                        0, (byte) 255, 0, (byte) 255,
                        0, 0, (byte) 255, (byte) 255,
                        (byte) 255, (byte) 255, (byte) 255, (byte) 255
                };
                MemorySegment.copy(rgba, 0, avifRGBImage.pixels(sourceRgb), ValueLayout.JAVA_BYTE, 0, rgba.length);
                assertOk(LibAvif.avifImageRGBToYUV(image, sourceRgb));

                encoder = LibAvif.avifEncoderCreate();
                avifEncoder.maxThreads(encoder, 1);
                avifEncoder.speed(encoder, LibAvif.AVIF_SPEED_FASTEST());
                avifEncoder.quality(encoder, 80);
                assertOk(LibAvif.avifEncoderWrite(encoder, image, output));
                assertTrue(avifRWData.size(output) > 0);

                decoder = LibAvif.avifDecoderCreate();
                decoded = LibAvif.avifImageCreateEmpty();
                assertOk(LibAvif.avifDecoderReadMemory(
                        decoder, decoded, avifRWData.data(output), avifRWData.size(output)));

                LibAvif.avifRGBImageSetDefaults(decodedRgb, decoded);
                avifRGBImage.format(decodedRgb, LibAvif.AVIF_RGB_FORMAT_RGBA());
                assertOk(LibAvif.avifRGBImageAllocatePixels(decodedRgb));
                decodedPixelsAllocated = true;
                assertOk(LibAvif.avifImageYUVToRGB(decoded, decodedRgb));
                assertEquals(2, avifRGBImage.width(decodedRgb));
                assertEquals(2, avifRGBImage.height(decodedRgb));
                assertTrue(avifRGBImage.pixels(decodedRgb).address() != 0);
            } finally {
                if (decodedPixelsAllocated) LibAvif.avifRGBImageFreePixels(decodedRgb);
                if (sourcePixelsAllocated) LibAvif.avifRGBImageFreePixels(sourceRgb);
                if (decoded.address() != 0) LibAvif.avifImageDestroy(decoded);
                if (decoder.address() != 0) LibAvif.avifDecoderDestroy(decoder);
                if (encoder.address() != 0) LibAvif.avifEncoderDestroy(encoder);
                LibAvif.avifRWDataFree(output);
                if (image.address() != 0) LibAvif.avifImageDestroy(image);
            }
        }
    }

    private static void assertOk(int result) {
        assertEquals(LibAvif.AVIF_RESULT_OK(), result,
                () -> LibAvif.avifResultToString(result).getString(0));
    }
}
