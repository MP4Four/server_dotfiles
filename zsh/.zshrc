setopt autocd
stty stop undef
setopt interactive_comments
setopt autopushd

HISTFILE="${XDG_CACHE_HOME:-${HOME}/.cache}/zsh/.zsh_history"
HISTSIZE=10000000
SAVEHIST=10000000
setopt appendhistory
setopt prompt_subst
setopt BANG_HIST
setopt EXTENDED_HISTORY
setopt INC_APPEND_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_SPACE
setopt HIST_VERIFY

# hide EOF sign ('%')
# PROMPT_EOL_MARK=""

[ -f "${XDG_CONFIG_HOME:-${HOME}}/shell/aliasrc" ] && . "${XDG_CONFIG_HOME:-${HOME}}/shell/aliasrc"

zmodload zsh/complist

autoload -Uz compinit
compinit -d ~/.cache/zcompdump # 开启官方补全引擎，并将缓存转储至 ~/.cache，减少对家目录的污染
_comp_options+=(globdots) # Include hidden files.
# 核心：补全时忽略大小写（打小写 a 自动匹配大写 A）
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*:*:*:*:*' menu select # 按两下 Tab 键可以像方向键一样在候选菜单里随意移动选择
zstyle ':completion:*' completer _expand _complete # 补全策略：优先尝试路径展开，其次尝试常规命令匹配
# 自动生成候选类型的友好描述语，并将补全项按类型（命令、目录、参数）自动分组高亮
zstyle ':completion:*' format '%BCompleting %d%b'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' list-colors '' # 补全列表自动借用系统的 $LS_COLORS 实现彩色区分
zstyle ':completion:*' list-prompt %SAt %p: Hit TAB for more, or the character to insert%s # 候选过多分页时，底部显示翻页百分比
# 让 Tab 补全菜单的颜色完美继承系统的 $LS_COLORS
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' verbose true # 补全时显示详细的解释性文本（如命令的作用描述）
# 针对 `kill` 命令补全的黑魔法：按 kill + Tab 时，自动渲染当前用户下所有进程的 PID、CPU、终端、运行时间及命令全路径
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# ==============================================================================
# 核心 Vi Mode 键盘流高阶配置
# ==============================================================================
bindkey -v               # 激活原生 Vi Mode 模式
export KEYTIMEOUT=1      # 极其重要：将 Esc 键的响应延迟缩短至 1 毫秒，拒绝按 Esc 退出时的滞后感

# 1. 现代化 Tab 补全菜单：支持 Vim 风格的 hjkl 漫游
zmodload zsh/complist
bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'l' vi-forward-char
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect ' ' accept-line          # 🌟 极客增补：按空格直接确认当前选中项并继续留在插入模式输入

# 2. 动态光标形状切换：Normal 模式变方块 (Block)，Insert 模式变竖线 (Beam)
function zle-keymap-select() {
    case ${KEYMAP} in
        vicmd)       echo -ne '\e[1 q' ;; # 切换为固定的方块光标
        viins|main)  echo -ne '\e[5 q' ;; # 切换为闪烁的竖线光标
    esac
}
zle -N zle-keymap-select

function zle-line-init() {
    zle -K viins     # 确保每次按下回车开启新的一行时，默认强制进入 Insert 输入模式
    echo -ne "\e[5 q"
}
zle -N zle-line-init

# 强力防御：确保终端初始化、命令执行完毕、以及意外刷新时，光标百分之百保持竖线
echo -ne "\e[5 q"
preexec() { echo -ne "\e[5 q" }
precmd()  { echo -ne "\e[5 q" } # 缝合进你原有的 precmd 逻辑或独立并存即可

# 3. 命令行一键呼叫 Vim 彻底编辑 (edit-command-line)
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M viins '^x' edit-command-line # Insert 模式下按 Ctrl+X 调起 Vim
bindkey -M vicmd '^x' edit-command-line # Normal 模式下按 Ctrl+X 调起 Vim

# 4. 全局快捷键对齐：让常用快捷键穿透 Insert(viins) 和 Normal(vicmd) 模式
# 这样无论你处于什么模式，这些高频键的操作逻辑都是绝对统一的
foreach mode in viins vicmd; do
    bindkey -M $mode '^a'    beginning-of-line                 # Ctrl + A : 飞到行首
    bindkey -M $mode '^e'    end-of-line                       # Ctrl + E : 飞到行尾
    bindkey -M $mode '^[[H'  beginning-of-line                 # Home 键  : 飞到行首
    bindkey -M $mode '^[[F'  end-of-line                       # End 键   : 飞到行尾
    bindkey -M $mode '^u'    backward-kill-line                # Ctrl + U : 强力剪切删除到行首
    bindkey -M $mode '^[[Z'  undo                              # Shift+Tab: 撤销上一步操作
    bindkey -M $mode '^[[3~' delete-char                       # Delete 键: 删除光标处字符
    bindkey -M $mode '^[[3;5~' kill-line                       # Ctrl Delete: 删除光标到行尾的所有文本
done

# 5. 针对特定模式的微调优化
bindkey -M viins '^?' backward-delete-char                    # Insert 模式：退格键(Backspace)行为修正
bindkey -M viins '^d' delete-char-or-list                     # Insert 模式：Ctrl+D 触发删除或列出补全
bindkey -M viins '^s' backward-word                           # Insert 模式：Ctrl+S 向左跳字
bindkey -M viins '^f' forward-word                         # Insert 模式：Ctrl+F 向右跳字（能顺手吃下自动建议）
bindkey -M viins '^w' backward-kill-word

# 修复 Vim 视觉模式(visual)和普通模式(vicmd)下的物理 Delete 键删词逻辑
bindkey -M vicmd  '^[[3~' vi-delete-char
bindkey -M visual '^[[3~' vi-delete

# 6. 经典组件联动
bindkey -s '^o' '^ulfcd\n'                                    # Ctrl + O : 清空当前行并就地拉起 lfcd

# ==============================================================================
# terminal tab title sync
# ==============================================================================
case "$TERM" in
    xterm*|rxvt*|Eterm|aterm|kterm|gnome*|alacritty|tmux*)
        # 针对 Arch 去掉了 debian_chroot，保留了 Python 虚拟环境提示 ${VIRTUAL_ENV:...}
        # %n = 用户名, %m = 主机名, %~ = 当前路径
        TERM_TITLE=$'\e]0;${VIRTUAL_ENV:+($(basename $VIRTUAL_ENV))}%n@%m: %~\a'
        ;;
    *)
        TERM_TITLE=""
        ;;
esac

# 每次命令输出后、新提示符出现前，自动敲一个空行
NEWLINE_BEFORE_PROMPT=yes

# 3. 挂载 Zsh 的 precmd 钩子函数
precmd() {
    # 如果定义了标题模版，则利用 print -P 动态渲染并写入终端标题栏
    if [ -n "$TERM_TITLE" ]; then
        print -Pnr -- "$TERM_TITLE"
    fi

    # 完美复刻 Kali：命令输出与下一个提示符之间自动补空行，但避开首次打开终端的尴尬第一行
    if [ "$NEWLINE_BEFORE_PROMPT" = "yes" ]; then
        if [ -z "${_NEW_LINE_BEFORE_PROMPT:-}" ]; then
            _NEW_LINE_BEFORE_PROMPT=1
        else
            print ""
        fi
    fi
}



# ==============================================================================
# 核心系统命令色彩黑魔法与通用别名
# ==============================================================================
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"

    # 批量为核心高频工具注入色彩灵魂
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
    alias diff='diff --color=auto'
    alias ip='ip --color=auto'

    # 让你的 man 帮助手册和 less 查看器彻底告别死板的黑白（强行渲染青色参数与绿色变量）
    export LESS_TERMCAP_mb=$'\E[1;31m'     # 闪烁元素：红色
    export LESS_TERMCAP_md=$'\E[1;36m'     # 粗体元素/函数/命令名：青色加粗
    export LESS_TERMCAP_me=$'\E[0m'        # 重置
    export LESS_TERMCAP_so=$'\E[01;33m'    # 搜索命中词/状态底栏：黄底黑字
    export LESS_TERMCAP_se=$'\E[0m'        # 重置
    export LESS_TERMCAP_us=$'\E[1;32m'     # 下划线元素/代码变量：绿色加下划线
    export LESS_TERMCAP_ue=$'\E[0m'        # 重置
fi

# 常用 ls 衍生别名
alias ll='ls -l'
alias la='ls -A'

# ==============================================================================
# 外部极客插件无缝集成 (高亮与智能历史建议)
# ==============================================================================
# 识别主流发行版（Arch/Debian）的本地插件路径并加载
# 自动命令建议插件
. "${HOME}/.config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" 
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244' # 锁定优雅、不刺眼的暗灰色建议

case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

force_color_prompt=yes # 强行拧开彩色渲染阀门

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
        color_prompt=yes # 确认终端完全符合 Ecma-48 彩色标准
    else
        color_prompt=
    fi
fi

function prompt_rainbow_precmd {
        echo $(pwd | perl -pe "
        BEGIN {
                binmode STDIN,  ':encoding(UTF-8)';
                binmode STDOUT, ':encoding(UTF-8)';
        }; s|^${HOME}|~|g; s|/([^/])[^/]*(?=/[^/]*[^/]*/)|/\$1|g
")
}
autoload -Uz clock_icon
configure_prompt() {
    prompt_symbol=㉿
    PROMPT='%B%F{202}[%F{177}%n%f$(clock_icon)%F{2}%M %F{188}$(prompt_rainbow_precmd)%F{202}]%F{reset_color}$%b '
    RPROMPT="%F{red}%(?..err%?)%f"
    unset prompt_symbol
}

if [ "$color_prompt" = yes ]; then
    VIRTUAL_ENV_DISABLE_PROMPT=1 # 禁用 Python 虚拟环境原生简陋的 (venv) 前缀，改由上面的皮肤宏进行精美渲染
    configure_prompt

    # ==============================================================================
    # 6. 官方级像素级代码高亮配置 (zsh-syntax-highlighting)
    # ==============================================================================
    if [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
        . /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
        ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern) # 开启主命令、括号匹配和模式识别三大高亮引擎
        ZSH_HIGHLIGHT_STYLES[default]=none
        ZSH_HIGHLIGHT_STYLES[unknown-token]=underline       # 输错的非法命令：强行添加下划线报警
        ZSH_HIGHLIGHT_STYLES[reserved-word]=fg=cyan,bold     # 内置保留字（如 if, for）：青色加粗
        ZSH_HIGHLIGHT_STYLES[suffix-alias]=fg=green,underline# 后缀别名：绿色加下划线
        ZSH_HIGHLIGHT_STYLES[global-alias]=fg=green,bold     # 全局别名：绿色加粗
        ZSH_HIGHLIGHT_STYLES[precommand]=fg=green,underline  # 前置命令（如 sudo, builtin）：绿色加下划线
        ZSH_HIGHLIGHT_STYLES[commandseparator]=fg=blue,bold  # 分号、管道符（; 、|）：蓝色加粗
        ZSH_HIGHLIGHT_STYLES[autodirectory]=fg=green,underline# 智能路径：符合 autocd 条件的目录加绿色下划线
        ZSH_HIGHLIGHT_STYLES[path]=bold                     # 合法路径：文本加粗提示
        ZSH_HIGHLIGHT_STYLES[path_pathseparator]=
        ZSH_HIGHLIGHT_STYLES[path_prefix_pathseparator]=
        ZSH_HIGHLIGHT_STYLES[globbing]=fg=blue,bold          # 路径通配符（如 *.py）：蓝色加粗
        ZSH_HIGHLIGHT_STYLES[history-expansion]=fg=blue,bold # 历史扩展控制符（如 !）：蓝色加粗
        ZSH_HIGHLIGHT_STYLES[command-substitution]=none
        ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]=fg=magenta,bold # 命令替换符 $()：品红加粗
        ZSH_HIGHLIGHT_STYLES[process-substitution]=none
        ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]=fg=magenta,bold # 进程替换符 <()：品红加粗
        ZSH_HIGHLIGHT_STYLES[single-hyphen-option]=fg=green   # 单横杠参数（如 -l）：绿色
        ZSH_HIGHLIGHT_STYLES[double-hyphen-option]=fg=green   # 双横杠参数（如 --help）：绿色
        ZSH_HIGHLIGHT_STYLES[back-quoted-argument]=none
        ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]=fg=blue,bold     # 反引号扩展 ``：蓝色加粗
        ZSH_HIGHLIGHT_STYLES[single-quoted-argument]=fg=yellow               # 单引号字符串：醒目的黄色
        ZSH_HIGHLIGHT_STYLES[double-quoted-argument]=fg=yellow               # 双引号字符串：黄色
        ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]=fg=yellow               # $'' 强转字符串：黄色
        ZSH_HIGHLIGHT_STYLES[rc-quote]=fg=magenta
        ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]=fg=magenta,bold   # 双引号内包含变量：品红加粗
        ZSH_HIGHLIGHT_STYLES[back-double-quoted-argument]=fg=magenta,bold     # 双引号内包含反斜杠转义：品红加粗
        ZSH_HIGHLIGHT_STYLES[back-dollar-quoted-argument]=fg=magenta,bold     # 转义的 $ 符号：品红加粗
        ZSH_HIGHLIGHT_STYLES[assign]=none
        ZSH_HIGHLIGHT_STYLES[redirection]=fg=blue,bold       # 重定向符号（如 >, >>, 2>&1）：蓝色加粗
        ZSH_HIGHLIGHT_STYLES[comment]=fg=black,bold          # 交互式输入的注释（#）：深邃的亮黑色
        ZSH_HIGHLIGHT_STYLES[named-fd]=none
        ZSH_HIGHLIGHT_STYLES[numeric-fd]=none
        ZSH_HIGHLIGHT_STYLES[arg0]=fg=cyan                  # 正确的标准可执行外部程序：高亮为青色
        ZSH_HIGHLIGHT_STYLES[bracket-error]=fg=red,bold      # 【🔥 括号错位检查】未闭合的右括号：红色闪烁加粗报错
        ZSH_HIGHLIGHT_STYLES[bracket-level-1]=fg=blue,bold    # 彩虹括号：第 1 层嵌套（蓝）
        ZSH_HIGHLIGHT_STYLES[bracket-level-2]=fg=green,bold   # 彩虹括号：第 2 层嵌套（绿）
        ZSH_HIGHLIGHT_STYLES[bracket-level-3]=fg=magenta,bold # 彩虹括号：第 3 层嵌套（品红）
        ZSH_HIGHLIGHT_STYLES[bracket-level-4]=fg=yellow,bold  # 彩虹括号：第 4 层嵌套（黄）
        ZSH_HIGHLIGHT_STYLES[bracket-level-5]=fg=cyan,bold    # 彩虹括号：第 5 层嵌套（青）
        ZSH_HIGHLIGHT_STYLES[cursor-matchingbracket]=standout # 光标停在括号上时，对应匹配的另一半括号高亮闪烁
    fi
else
    PROMPT='${debian_chroot:+($debian_chroot)}%n@%m:%~%(#.#.$) ' # 恶劣的无色 TTY 终端下的保底极简提示符
    :
fi
unset color_prompt force_color_prompt # 回收环境变量内存

# 语法高亮插件（必须放在最后加载）
for hl_file in \
    "/usr/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh" \
    "/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "/usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"; do
    if [ -f "$hl_file" ]; then
        source "$hl_file"
        # 如果加载的是常规的高亮插件，拧开彩虹括号匹配开关
        ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern) 2>/dev/null
        break # 找到了就立刻停止探测高亮插件
    fi
done

export PATH="${GOPATH}/bin:${PATH}:/home/szf/.local/bin:/home/szf/tools/pwndbg-dev/bin"

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/home/szf/miniconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/home/szf/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/home/szf/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/home/szf/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

conda activate pwn

