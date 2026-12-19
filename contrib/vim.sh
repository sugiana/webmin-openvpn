if [ ! -f ~/.vimrc ]; then
    echo "set mouse=r" > ~/.vimrc
fi

if [ ! -f /etc/vim/vimrc.local ]; then
    cp -v vimrc.local /etc/vim/
fi
