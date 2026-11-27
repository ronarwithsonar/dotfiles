# tmux 3-pane layout.
alias po='tmux split-window -h \; \
split-window -h \; \
select-layout "8902,424x82,0,0{104x82,0,0,0,214x82,105,0,1,104x82,320,0,2}" \; \
select-pane -t 1 \; send-keys "clear" Enter \; \
select-pane -t 2 \; send-keys "cd products && clear" Enter \; \
select-pane -t 3 \; send-keys "clear" Enter \; \
select-pane -t 2
'
