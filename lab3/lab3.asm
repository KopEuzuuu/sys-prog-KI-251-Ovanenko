global _start

section .text
_start:
    ; Системний виклик write для виведення групи та прізвища
    mov rax, 1          ; Номер системного виклику sys_write
    mov rdi, 1          ; Стандартний потік виводу (stdout)
    mov rsi, message    ; Вказівник на початок повідомлення
    mov rdx, 16         ; Довжина: 15 символів "KI-251 Ovanenko" + 1 байт '\n'
    syscall

    ; Системний виклик exit для завершення програми
    mov rax, 60         ; Номер системного виклику sys_exit
    xor rdi, rdi        ; Статус виходу 0
    syscall

section .data
    message: db "KI-251 Ovanenko", 10
