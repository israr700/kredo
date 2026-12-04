# Kredo – Credit & Udhaar Book
Developed by Israr

## Step 1: splash, onboarding, setup, dashboard

Termux (pehli dafa):
    cd ~ && rm -rf kredo && mkdir kredo && cd kredo
    unzip -o /sdcard/Download/Kredo_Step1.zip
    cd kredo
    git init && git add . && git commit -m "Kredo step 1"
    git branch -M main
    gh repo create kredo --private --source=. --push
    sleep 15; gh run watch
    gh run download -n Kredo -D /sdcard/Download/Kredo
