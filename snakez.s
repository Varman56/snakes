.section .rodata
msg_win:    .string "YOU WIN!"
msg_over:   .string "GAME OVER"
char_hash:  .string "#"
char_O:     .string "O"
char_o:     .string "o"
char_star:  .string "*"

.section .data
.globl snake_length
snake_length: .long 3

.globl game_running
game_running: .long 1

.globl dir_x
dir_x: .long 1

.globl dir_y
dir_y: .long 0

.equ WIDTH, 40
.equ HEIGHT, 20
.equ MAX_SNAKE, 300
.equ DELAY, 160000

.equ KEY_DOWN, 0402
.equ KEY_UP, 0403
.equ KEY_LEFT, 0404
.equ KEY_RIGHT, 0405

.section .bss
.globl snake
snake: .zero 2400

.globl food
food: .zero 8

.globl ptr_stdscr
ptr_stdscr: .zero 8

.section .text
.globl main

init_game:
    pushq %rbp
    movq %rsp, %rbp

    movl $1, dir_x(%rip)
    movl $0, dir_y(%rip)

    call initscr
    movq %rax, ptr_stdscr(%rip)

    call noecho

    movl $0, %edi
    call curs_set

    movq ptr_stdscr(%rip), %rdi
    movl $1, %esi
    call keypad

    movq ptr_stdscr(%rip), %rdi
    movl $1, %esi
    call nodelay

    movl $0, %edi
    call time
    movl %eax, %edi
    call srand

    movl $0, %ecx
init_loop:
    movl snake_length(%rip), %eax
    cmpl %eax, %ecx
    jge init_done

    movl %ecx, %eax
    imul $8, %eax
    leaq snake(%rip), %rdx
    addq %rax, %rdx

    movl $20, %eax
    subl %ecx, %eax
    movl %eax, 0(%rdx)

    movl $10, 4(%rdx)

    incl %ecx
    jmp init_loop

init_done:
    leave
    ret

is_snake_cell:
    pushq %rbp
    movq %rsp, %rbp
    
    movl $0, %ecx

check_loop:
    cmpl snake_length(%rip), %ecx
    jge check_false

    movl %ecx, %eax
    imul $8, %eax
    leaq snake(%rip), %rdx
    addq %rax, %rdx

    movl 0(%rdx), %r8d
    movl 4(%rdx), %r9d

    cmpl %edi, %r8d
    jne next_iter
    cmpl %esi, %r9d
    jne next_iter

    movl $1, %eax
    leave
    ret

next_iter:
    incl %ecx
    jmp check_loop

check_false:
    movl $0, %eax
    leave
    ret

spawn_food:
    pushq %rbp
    movq %rsp, %rbp
    subq $16, %rsp

spawn_retry:
    call rand
    cltd
    movl $39, %ecx
    idivl %ecx
    addl $1, %edx
    movl %edx, -8(%rbp)

    call rand
    cltd
    movl $19, %ecx
    idivl %ecx
    addl $1, %edx
    movl %edx, -12(%rbp)

    movl -8(%rbp), %edi
    movl -12(%rbp), %esi
    call is_snake_cell
    cmpl $1, %eax
    je spawn_retry

    movl -8(%rbp), %eax
    movl %eax, food(%rip)
    movl -12(%rbp), %eax
    movl %eax, food+4(%rip)

    leave
    ret

draw_border:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp

    movl $0, %ebx
border_x_loop:
    cmpl $WIDTH, %ebx
    jg border_y_start

    movl $0, %edi
    movl %ebx, %esi
    movl $35, %edx
    call mvaddch

    movl $HEIGHT, %edi
    movl %ebx, %esi
    movl $35, %edx
    call mvaddch

    incl %ebx
    jmp border_x_loop

border_y_start:
    movl $0, %ebx
border_y_loop:
    cmpl $HEIGHT, %ebx
    jg border_done

    movl %ebx, %edi
    movl $0, %esi
    movl $35, %edx
    call mvaddch

    movl %ebx, %edi
    movl $WIDTH, %esi
    movl $35, %edx
    call mvaddch

    incl %ebx
    jmp border_y_loop

border_done:
    addq $8, %rsp
    popq %rbx
    leave
    ret

draw_snake:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp

    movl $0, %ebx
draw_snake_loop:
    cmpl snake_length(%rip), %ebx
    jge draw_snake_done

    movl %ebx, %eax
    imul $8, %eax
    leaq snake(%rip), %rcx
    addq %rax, %rcx

    movl 4(%rcx), %edi
    movl 0(%rcx), %esi
    
    movl $111, %edx
    cmpl $0, %ebx
    jne not_head
    movl $79, %edx
not_head:
    
    call mvaddch

    incl %ebx
    jmp draw_snake_loop

draw_snake_done:
    addq $8, %rsp
    popq %rbx
    leave
    ret

draw_food:
    pushq %rbp
    movq %rsp, %rbp

    movl food+4(%rip), %edi
    movl food(%rip), %esi
    movl $42, %edx
    call mvaddch

    leave
    ret

move_snake:
    pushq %rbp
    movq %rsp, %rbp

    movl snake_length(%rip), %ecx
    decl %ecx
    
move_loop:
    cmpl $0, %ecx
    jle move_head

    movl %ecx, %eax
    imul $8, %eax
    leaq snake(%rip), %rdx
    addq %rax, %rdx

    movl -8(%rdx), %r10d
    movl %r10d, 0(%rdx)
    movl -4(%rdx), %r10d
    movl %r10d, 4(%rdx)

    decl %ecx
    jmp move_loop

move_head:
    movl snake(%rip), %eax
    addl dir_x(%rip), %eax
    movl %eax, snake(%rip)

    movl snake+4(%rip), %eax
    addl dir_y(%rip), %eax
    movl %eax, snake+4(%rip)

    leave
    ret

handle_input:
    pushq %rbp
    movq %rsp, %rbp

    call getch
    
    cmpl $KEY_UP, %eax
    je case_up
    cmpl $KEY_DOWN, %eax
    je case_down
    cmpl $KEY_LEFT, %eax
    je case_left
    cmpl $KEY_RIGHT, %eax
    je case_right
    cmpl $113, %eax
    je case_quit
    cmpl $81, %eax
    je case_quit
    jmp input_done

case_up:
    movl dir_y(%rip), %edx
    cmpl $0, %edx
    jne input_done
    movl $0, dir_x(%rip)
    movl $-1, dir_y(%rip)
    jmp input_done

case_down:
    movl dir_y(%rip), %edx
    cmpl $0, %edx
    jne input_done
    movl $0, dir_x(%rip)
    movl $1, dir_y(%rip)
    jmp input_done

case_left:
    movl dir_x(%rip), %edx
    cmpl $0, %edx
    jne input_done
    movl $-1, dir_x(%rip)
    movl $0, dir_y(%rip)
    jmp input_done

case_right:
    movl dir_x(%rip), %edx
    cmpl $0, %edx
    jne input_done
    movl $1, dir_x(%rip)
    movl $0, dir_y(%rip)
    jmp input_done

case_quit:
    movl $0, game_running(%rip)

input_done:
    leave
    ret

check_collision:
    pushq %rbp
    movq %rsp, %rbp

    movl snake(%rip), %r8d
    movl snake+4(%rip), %r9d

    cmpl $0, %r8d
    jle collides
    cmpl $WIDTH, %r8d
    jge collides

    cmpl $0, %r9d
    jle collides
    cmpl $HEIGHT, %r9d
    jge collides

    movl $1, %ecx
self_coll_loop:
    cmpl snake_length(%rip), %ecx
    jge no_collision

    movl %ecx, %eax
    imul $8, %eax
    leaq snake(%rip), %rdx
    addq %rax, %rdx

    cmpl 0(%rdx), %r8d
    jne self_coll_next
    cmpl 4(%rdx), %r9d
    jne self_coll_next
    
    jmp collides

self_coll_next:
    incl %ecx
    jmp self_coll_loop

collides:
    movl $1, %eax
    leave
    ret

no_collision:
    movl $0, %eax
    leave
    ret

ate_food:
    pushq %rbp
    movq %rsp, %rbp

    movl snake(%rip), %eax
    cmpl food(%rip), %eax
    jne ate_false

    movl snake+4(%rip), %eax
    cmpl food+4(%rip), %eax
    jne ate_false

    movl snake_length(%rip), %eax
    decl %eax
    imul $8, %eax
    leaq snake(%rip), %rdx
    addq %rax, %rdx

    movl 0(%rdx), %ecx
    movl 4(%rdx), %r8d

    movl %ecx, 8(%rdx)
    movl %r8d, 12(%rdx)

    incl snake_length(%rip)
    call spawn_food
    movl $1, %eax
    leave
    ret

ate_false:
    movl $0, %eax
    leave
    ret

main:
    pushq %rbp
    movq %rsp, %rbp

    call init_game
    call spawn_food

game_loop:
    movl game_running(%rip), %eax
    cmpl $0, %eax
    je game_end

    call clear
    call handle_input
    call move_snake

    call check_collision
    cmpl $1, %eax
    je game_over

    call ate_food

    call draw_border
    call draw_snake
    call draw_food

    call refresh

    movl $DELAY, %edi
    call usleep

    jmp game_loop

game_over:
    movl $HEIGHT, %eax
    cltd
    movl $2, %ecx
    idivl %ecx
    movl %eax, %edi

    movl $WIDTH, %eax
    cltd
    movl $2, %ecx
    idivl %ecx
    subl $7, %eax
    movl %eax, %esi

    leaq msg_over(%rip), %rdx
    movl $0, %eax
    call mvprintw

    call refresh
    
    movl $2, %edi
    call sleep

game_end:
    call endwin
    movl $0, %eax
    leave
    ret
