from PIL import Image
import os

files = [
    'assets/cat_idle.png',
    'assets/cat_jump.png',
    'assets/cat_walk.png',
    'assets/chocolate_icecream.png'
]

for fpath in files:
    if os.path.exists(fpath):
        try:
            img = Image.open(fpath).convert("RGBA")
            datas = img.getdata()

            newData = []
            for item in datas:
                # If pixel is very close to white, make it transparent
                if item[0] >= 235 and item[1] >= 235 and item[2] >= 235:
                    newData.append((255, 255, 255, 0))
                else:
                    newData.append(item)

            img.putdata(newData)
            img.save(fpath, "PNG")
            print(f"Successfully processed: {fpath}")
        except Exception as e:
            print(f"Failed to process {fpath}: {str(e)}")
    else:
        print(f"File not found: {fpath}")
