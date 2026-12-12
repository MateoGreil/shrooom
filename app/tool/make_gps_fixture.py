import sys
import piexif
from PIL import Image

gps = {
    piexif.GPSIFD.GPSVersionID: (2, 3, 0, 0),
    piexif.GPSIFD.GPSLatitudeRef: b"N",
    piexif.GPSIFD.GPSLatitude: ((48, 1), (51, 1), (2367, 100)),
    piexif.GPSIFD.GPSLongitudeRef: b"E",
    piexif.GPSIFD.GPSLongitude: ((2, 1), (21, 1), (799, 100)),
    piexif.GPSIFD.GPSAltitudeRef: 0,
    piexif.GPSIFD.GPSAltitude: (35000, 100),
}
exif = {"GPS": gps, "0th": {piexif.ImageIFD.Make: b"Shrooom", piexif.ImageIFD.DateTime: b"2026:10:14 09:41:00"}}
img = Image.new("RGB", (16, 16), (44, 81, 52))
img.save(sys.argv[1], "JPEG", exif=piexif.dump(exif), quality=90)
