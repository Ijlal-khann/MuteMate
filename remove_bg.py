from PIL import Image
import os

paths = [
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\lectures_island.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\instructor_island.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\games_volcano.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\shop_cart.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\fox_mascot.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\robot_mascot.png"
]

def remove_background(path):
    if not os.path.exists(path):
        print(f"File not found: {path}")
        return
    
    try:
        img = Image.open(path).convert("RGBA")
        datas = img.getdata()
        
        newData = []
        for item in datas:
            # If the pixel is very close to white (allow some margin for compression artifacts)
            if item[0] > 240 and item[1] > 240 and item[2] > 240:
                newData.append((255, 255, 255, 0))
            else:
                newData.append(item)
        
        img.putdata(newData)
        img.save(path, "PNG")
        print(f"Successfully processed: {path}")
    except Exception as e:
        print(f"Error processing {path}: {e}")

if __name__ == "__main__":
    for p in paths:
        remove_background(p)
