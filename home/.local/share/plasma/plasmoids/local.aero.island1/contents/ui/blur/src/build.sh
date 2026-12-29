#!/bin/bash
# Rebuilds the blur helper (needed only if a Qt or KDE update stops it from loading).
cd "$(dirname "$0")" && I="-I/usr/include/KF6/KWindowSystem $(pkg-config --cflags Qt6Qml Qt6Gui Qt6Core)" &&
/usr/lib/qt6/moc $I hudblur.cpp -o hudblur.moc &&
g++ -std=c++20 -O2 -fPIC -shared -fno-gnu-unique -I. $I hudblur.cpp -o ../libhudbluraero1.so $(pkg-config --libs Qt6Qml Qt6Gui Qt6Core) -lKF6WindowSystem && rm hudblur.moc && echo built
