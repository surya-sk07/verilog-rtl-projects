# # make_img.py
# from PIL import Image, ImageDraw
# img = Image.new("L", (256, 256), 0)
# draw = ImageDraw.Draw(img)
# draw.rectangle([50, 50, 200, 200], fill=255)
# draw.ellipse([90, 90, 160, 160], fill=0)
# img.save("input.pgm")

# make input.pgm from an img
from PIL import Image

img = Image.open("img(3).jpg").convert("L")
img.save("input.pgm")

w, h = img.size
print(f"Saved input.pgm! Set IMG_W = {w}, IMG_H = {h}")