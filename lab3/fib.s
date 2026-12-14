.intel_syntax noprefix

.section .rodata
# Константні рядки виносимо в секцію тільки для читання, щоб захистити їх від перезапису
prompt_msg: .asciz "Enter the Fibonacci number you want to calculate (0-93): "
fmt_scan:   .asciz "%d"
err_msg:    .asciz "Please enter a number between 0 and 93.\n"
fmt_out:    .asciz "The %dth Fibonacci number is %llu\n"

.section .text
.global main    # Відкриваємо точку входу main для лінкера

# Рекурсивна функція fibonacci(unsigned int n)
# За System V AMD64 ABI аргумент n приходить у rdi (edi), а результат повертається у rax
fibonacci:
    # Пролог: створюємо окремий стековий кадр для поточного виклику рекурсії
    push rbp                # Зберігаємо адресу попереднього кадру, щоб повернутись після ret
    mov rbp, rsp            # Фіксуємо базу нового кадру
    push rbx                # rbx має зберігатись функцією (callee-saved), тому ховаємо його в стек
    sub rsp, 24             # Місце під локальну копію n + вирівнювання стеку по 16 байт перед call

    # Кладемо n у стек, бо рекурсивні виклики перезапишуть регістр edi
    mov DWORD PTR [rbp - 20], edi

    # Базовий випадок n == 0, щоб зупинити рекурсію
    cmp DWORD PTR [rbp - 20], 0
    jne .L_check_one
    xor eax, eax            # Повертаємо 0 (xor швидший і коротший за mov rax, 0)
    jmp .L_fib_end

.L_check_one:
    # Базовий випадок n == 1
    cmp DWORD PTR [rbp - 20], 1
    jne .L_recursive
    mov eax, 1              # Повертаємо 1 через регістр результату rax
    jmp .L_fib_end

.L_recursive:
    # Обчислюємо fibonacci(n - 1)
    mov eax, DWORD PTR [rbp - 20]
    sub eax, 1
    mov edi, eax            # Передаємо (n - 1) як перший аргумент у edi
    call fibonacci          # Зберігає адресу повернення на стеку і переходить у функцію
    mov rbx, rax            # Ховаємо результат у rbx, бо другий виклик перезапише rax

    # Обчислюємо fibonacci(n - 2)
    mov eax, DWORD PTR [rbp - 20] # Беремо вихідне n зі свого кадру стеку
    sub eax, 2
    mov edi, eax            # Передаємо (n - 2) у edi
    call fibonacci          # Результат повертається у rax
    add rax, rbx            # Додаємо fibonacci(n - 1) + fibonacci(n - 2)

.L_fib_end:
    # Епілог: прибираємо локальні дані і відновлюємо збережені регістри
    add rsp, 24             # Звільняємо виділені 24 байти стеку
    pop rbx                 # Повертаємо старе значення rbx
    pop rbp                 # Відновлюємо базу попереднього кадру
    ret                     # Знімаємо адресу повернення зі стеку і виходимо

main:
    # Пролог main
    push rbp
    mov rbp, rsp
    sub rsp, 16             # Виділяємо 16 байт: під змінну int n ([rbp - 4]) і вирівнювання стеку

    # Запит числа у користувача
    lea rdi, [rip + prompt_msg] # 1-й аргумент printf: RIP-відносна адреса рядка (для PIE)
    xor eax, eax                # Для варіативних функцій (printf) обнуляємо al (0 XMM-регістрів)
    call printf@PLT

    # Зчитування n з клавіатури
    lea rdi, [rip + fmt_scan]   # 1-й аргумент scanf: формат "%d"
    lea rsi, [rbp - 4]          # 2-й аргумент: передаємо адресу n на стеку (&n)
    xor eax, eax
    call scanf@PLT

    # Перевірка діапазону 0..93 (більші числа Фібоначчі переповнюють 64-бітний unsigned long long)
    mov eax, DWORD PTR [rbp - 4]
    cmp eax, 0
    jl .L_invalid
    cmp eax, 93
    jg .L_invalid

    # Виклик fibonacci(n)
    mov edi, DWORD PTR [rbp - 4]
    call fibonacci

    # Виведення результату
    lea rdi, [rip + fmt_out]     # 1-й аргумент: рядок формату
    mov esi, DWORD PTR [rbp - 4] # 2-й аргумент (%d): введене n
    mov rdx, rax                 # 3-й аргумент (%llu): обчислене число
    xor eax, eax
    call printf@PLT

    xor eax, eax                 # Код виходу 0 (успішно)
    leave                        # Очищає стековий кадр (еквівалент mov rsp, rbp + pop rbp)
    ret

.L_invalid:
    # Повідомлення про некоректний ввід
    lea rdi, [rip + err_msg]
    xor eax, eax
    call printf@PLT

    mov eax, 1                   # Код виходу 1 (помилка вхідних даних)
    leave
    ret

# Вказуємо лінкеру, що виконуваний стек не потрібен (прибирає попередження ld)
.section .note.GNU-stack,"",@progbits
