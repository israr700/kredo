# Kredo – Credit & Udhaar Book (v2.0, complete)
Developed by Israr

Features: customers & suppliers, gave/got entries with calculator, note, date, due date and bill photo,
running-balance ledger, WhatsApp/SMS reminders, call, PDF statements and business report, cashbook,
reports (today/7 days/month/year/all), multi-business, 154 currencies, 5 languages (English, Urdu, Arabic, Hindi, Spanish; RTL),
dark mode, PIN + fingerprint lock, backup & restore, demo data, motion animations everywhere.

## Update (Termux)
    cd ~/kredo
    rm -rf kredo_new && mkdir kredo_new
    unzip -o /sdcard/Download/Kredo_v2_Complete.zip -d kredo_new
    cp -r kredo_new/kredo/. kredo/
    cd kredo
    git add -A && git commit -m "Kredo v2 complete"
    git push
    sleep 20; gh run watch
    gh run download -n Kredo -D /sdcard/Download/Kredo
