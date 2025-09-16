# Bin Packing MIPS with First-Fit,Best-Fit Algorithm and Output to File;
################## PREPARED BY ######################
# NAME                     # ID
# FARIS SAWALMEH          1220013
# ALI KOK                 1220375
#####################################################
.data
# === UI Messages ===
prompt_title:     .asciiz "\n===== Bin Packing MIPS Solver =====\n"             # Title message
prompt_input:     .asciiz "\n[!] Please enter the input filename: "             # Prompt for filename
option_ff:        .asciiz "\n[FF] Apply First-Fit Algorithm"                   # Option FF
option_bf:        .asciiz "\n[BF] Apply Best-Fit Algorithm"                    # Option BF
option_exit:      .asciiz "\n[Q] Exit\nChoose an option: "                    # Option Quit
thank_you:        .asciiz "\nProgram closed. Goodbye!\n"                     # Exit message

msg_no_file:      .asciiz "\n[X] Error: File not found.\n"                    # File error
msg_invalid_opt:  .asciiz "\n[X] Invalid selection, try again.\n"              # Invalid option
loaded_msg:       .asciiz "\nLoaded from file successfully.\n"              # File loaded
item_label:       .asciiz "Item "                                            # Label for item
colon_space:      .asciiz ": "                                              # Colon separator
newline:          .asciiz "\n"                                              # New line
comma_space:      .asciiz ", "                                              # Comma separator
bin_prefix:       .asciiz "Bin "                                            # Bin prefix
output_filename:  .asciiz "output.txt"                                      # Output file name
zero_float:       .float 0.0                                               # Zero float constant

# === Buffers ===
filename:         .space 64                                                # File name input buffer
rawdata:          .space 1024                                              # Buffer to hold file content
input_option:     .space 4                                                 # Option input buffer
.align 2
float_items:      .space 400                                               # Parsed float items (max 100 floats)
bin_ptrs:         .space 400                                               # Pointers to dynamically allocated bins
bin_fill:         .space 400                                               # Fill level per bin
bin_counts:       .space 400                                               # Number of items in each bin

.text
.globl main        # Declare 'main' as a global label (program entry point)

main:
    li $v0, 4              # Load syscall code 4 (print string)
    la $a0, prompt_title   # Load address of the program title string into $a0
    syscall                # Make the system call to print the title

    li $v0, 4              # Load syscall code 4 (print string)
    la $a0, prompt_input   # Load address of the prompt asking for input filename
    syscall                # Print the filename prompt

    li $v0, 8              # Load syscall code 8 (read string from user)
    la $a0, filename       # Load address of the buffer to store filename
    li $a1, 64             # Set the maximum number of characters to read
    syscall                # Read the filename input from user

    la $t0, filename       # Load the address of the filename into $t0
remove_nl:
    lb $t1, 0($t0)         # Load byte from the current character of the filename
    beq $t1, 10, rm_done   # If it's newline ('\n'), jump to rm_done
    beqz $t1, rm_done      # If it's null terminator, end of string, jump to rm_done
    addiu $t0, $t0, 1      # Move to next character in the string
    j remove_nl            # Repeat the loop
rm_done:
    sb $zero, 0($t0)       # Replace newline with null terminator to clean string

    li $v0, 13             # Load syscall code 13 (open file)
    la $a0, filename       # Pass filename
    li $a1, 0              # Open in read mode
    syscall                # Make system call to open file
    bltz $v0, file_error   # If return value < 0, file open failed
    move $s0, $v0          # Save file descriptor in $s0

    li $v0, 14             # Load syscall code 14 (read from file)
    move $a0, $s0          # File descriptor
    la $a1, rawdata        # Buffer to store file contents
    li $a2, 1024           # Maximum number of bytes to read
    syscall                # Read the file

    li $v0, 16             # Load syscall code 16 (close file)
    move $a0, $s0          # File descriptor
    syscall                # Close the input file

    jal parse_float_csv    # Call the float parser to convert raw data to float array

    li $v0, 4              # Print "Loaded successfully" message
    la $a0, loaded_msg
    syscall

    li $t0, 0              # Initialize item index counter
    la $t1, float_items    # Load the base address of float_items array
print_loop:
    li $t2, 100            # Limit to maximum of 100 items
    beq $t0, $t2, done_print  # Exit if 100 items printed
    lwc1 $f12, 0($t1)      # Load current float value into $f12
    mtc1 $zero, $f4        # Load 0.0 into $f4
    c.eq.s $f12, $f4       # Compare if float value == 0.0
    bc1t done_print        # If so, stop printing (zero means no more items)

    li $v0, 4              # Print "Item " label
    la $a0, item_label
    syscall

    li $v0, 1              # Print item number
    move $a0, $t0
    addi $a0, $a0, 1       # Add 1 to make it 1-based index
    syscall

    li $v0, 4              # Print ": "
    la $a0, colon_space
    syscall

    li $v0, 2              # Print float value
    lwc1 $f12, 0($t1)
    syscall

    li $v0, 4              # Print newline
    la $a0, newline
    syscall

    addiu $t0, $t0, 1      # Move to next item index
    addiu $t1, $t1, 4      # Move to next float (each is 4 bytes)
    j print_loop           # Repeat

done_print:
menu_loop:
    li $v0, 4
    la $a0, option_ff      # Show First-Fit option
    syscall
    li $v0, 4
    la $a0, option_bf      # Show Best-Fit option
    syscall
    li $v0, 4
    la $a0, option_exit    # Show Quit option
    syscall

    li $v0, 8              # Read user input
    la $a0, input_option   # Buffer to store the input
    li $a1, 4              # Read up to 4 characters
    syscall

    lb $t0, input_option   # Load first character of the option
    li $t1, 'F'            # ASCII for F
    li $t2, 'f'            # ASCII for f
    li $t3, 'B'            # ASCII for B
    li $t4, 'b'            # ASCII for b
    li $t5, 'Q'            # ASCII for Q
    li $t6, 'q'            # ASCII for q

    beq $t0, $t1, run_first_fit   # If 'F', run First-Fit
    beq $t0, $t2, run_first_fit   # If 'f', run First-Fit
    beq $t0, $t3, run_best_fit    # If 'B', run Best-Fit
    beq $t0, $t4, run_best_fit    # If 'b', run Best-Fit
    beq $t0, $t5, quit_program    # If 'Q', quit
    beq $t0, $t6, quit_program    # If 'q', quit

    li $v0, 4              # Print invalid option message
    la $a0, msg_invalid_opt
    syscall
    j menu_loop            # Go back to menu


run_first_fit:
    li $s0, 0                   # Index of current item
    la $s1, float_items         # Load base address of float_items into $s1
    li $s6, 0                   # Number of bins used

    li $v0, 13                  # Syscall to open file (create for writing)
    la $a0, output_filename     # File name: "output.txt"
    li $a1, 1                   # Flag: write-only
    li $a2, 0                   # Mode: not used here
    syscall
    move $s7, $v0               # Save file descriptor
    bltz $s7, file_error        # If file could not be opened, jump to error

# ==================== FIRST FIT LOOP ====================
ff_loop:
    lwc1 $f0, 0($s1)            # Load current float item into $f0
    mtc1 $zero, $f2             # Move zero to float $f2
    c.eq.s $f0, $f2             # Check if item == 0 (end of input)
    bc1t ff_done                # If so, we're done

    li $s2, 0                   # Start checking from bin 0
# Try to place item in an existing bin
search_bin:
    bge $s2, $s6, create_bin    # If we've checked all bins, create a new one
    mul $s3, $s2, 4             # Calculate offset for bin s2
    la $t4, bin_fill
    add $t4, $t4, $s3
    lwc1 $f3, 0($t4)            # Load current fill level of bin s2
    add.s $f4, $f3, $f0         # Calculate new fill level if item is added
    li $t5, 1
    mtc1 $t5, $f5
    cvt.s.w $f5, $f5            # Convert 1 to float
    c.le.s $f4, $f5             # Check if item fits (sum <= 1.0)
    bc1f next_bin               # If not, check next bin
    swc1 $f4, 0($t4)            # Update bin fill level

    la $t6, bin_ptrs
    add $t6, $t6, $s3
    lw $t7, 0($t6)              # Get pointer to bin's memory space

    la $t8, bin_counts
    add $t8, $t8, $s3
    lw $s3, 0($t8)              # Get number of items in this bin
    mul $s4, $s3, 4
    add $s5, $t7, $s4           # Calculate address to store new item
    swc1 $f0, 0($s5)            # Store item in bin
    addi $s3, $s3, 1
    sw $s3, 0($t8)              # Increment bin item count
    j next_item

next_bin:
    addiu $s2, $s2, 1
    j search_bin

# Create new bin and add current item
create_bin:
    li $a0, 40
    li $v0, 9                   # syscall 9 = malloc
    syscall
    move $t7, $v0               # $t7 points to allocated memory (bin)

    mul $s3, $s6, 4
    la $t6, bin_ptrs
    add $t6, $t6, $s3
    sw $t7, 0($t6)              # Save pointer to bin memory

    swc1 $f0, 0($t7)            # Store item in first position of bin
    la $t4, bin_fill
    add $t4, $t4, $s3
    swc1 $f0, 0($t4)            # Set initial fill level
    la $t8, bin_counts
    add $t8, $t8, $s3
    li $s3, 1
    sw $s3, 0($t8)              # Set item count = 1
    addiu $s6, $s6, 1           # Increment bin count

next_item:
    addiu $s0, $s0, 1
    addiu $s1, $s1, 4           # Move to next item
    j ff_loop

# ========== DONE INSERTING ITEMS ==========
ff_done:
    li $s0, 0                   # Reset bin index
# Print and write each bin
print_bins:
    bge $s0, $s6, done_bins

    li $v0, 4
    la $a0, bin_prefix          # Print "Bin "
    syscall
    li $v0, 1
    move $a0, $s0               # Print bin index
    syscall
    li $v0, 4
    la $a0, colon_space         # Print ": "
    syscall

    mul $s1, $s0, 4
    la $t4, bin_ptrs
    add $t4, $t4, $s1
    lw $t5, 0($t4)              # Get pointer to bin
    la $t8, bin_counts
    add $t8, $t8, $s1
    lw $s2, 0($t8)              # Get number of items in bin

    li $s3, 0                   # Reset item index
print_items:
    bge $s3, $s2, end_line
    mul $s4, $s3, 4
    add $s5, $t5, $s4
    lwc1 $f12, 0($s5)           # Load item from bin

    li $v0, 2
    syscall                     # Print float item
    li $v0, 4
    la $a0, comma_space
    syscall

    li $v0, 15
    move $a0, $s7
    move $a1, $s5
    li $a2, 4
    syscall                     # Write float to file (raw binary)

    li $v0, 15
    move $a0, $s7
    la $a1, comma_space
    li $a2, 2
    syscall                     # Write comma to file

    addiu $s3, $s3, 1
    j print_items

end_line:
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 15
    move $a0, $s7
    la $a1, newline
    li $a2, 1
    syscall                     # Write newline to file

    addiu $s0, $s0, 1
    j print_bins

done_bins:
    li $v0, 16
    move $a0, $s7
    syscall                     # Close file
    j menu_loop

run_best_fit:
    li $s0, 0                   # Index of current item
    la $s1, float_items         # Load base address of float_items into $s1
    li $s6, 0                   # Number of bins used

    li $v0, 13                  # Syscall to open file (create for writing)
    la $a0, output_filename     # File name: "output.txt"
    li $a1, 1                   # Flag: write-only
    li $a2, 0                   # Mode: not used here
    syscall
    move $s7, $v0               # Save file descriptor
    bltz $s7, file_error        # If file could not be opened, jump to error

# ==================== BEST FIT LOOP ====================
bf_loop:
    lwc1 $f0, 0($s1)            # Load current float item into $f0
    mtc1 $zero, $f2             # Move zero to float $f2
    c.eq.s $f0, $f2             # Compare item in $f0 with 0.0 (check for end of input)
    bc1t bf_done                # If so, we're done

    li $s2, 0                   # Start checking from bin 0
    li $t9, -1                  # Initialize best bin index to -1 (none found)
    lwc1 $f7, zero_float        # Initialize smallest remaining space (start with 2.0)
    li $t0, 2
    mtc1 $t0, $f7
    cvt.s.w $f7, $f7

# Try to find the best bin for this item
search_best_bin:
    bge $s2, $s6, check_best_bin # If we've checked all bins, see if we found one
    mul $s3, $s2, 4             # Calculate offset for bin s2
    la $t4, bin_fill
    add $t4, $t4, $s3
    lwc1 $f3, 0($t4)            # Load current fill level of bin s2
    add.s $f4, $f3, $f0         # Calculate new fill level if item is added
    li $t5, 1
    mtc1 $t5, $f5
    cvt.s.w $f5, $f5            # Convert 1 to float
    c.le.s $f4, $f5             # Check if item fits (sum <= 1.0)
    bc1f next_best_bin          # If not, check next bin
    
    # Calculate remaining space if we add this item
    sub.s $f6, $f5, $f4         # $f6 = 1.0 - ($f3 + $f0)
    
    # Compare with current best remaining space
    c.lt.s $f6, $f7             # Is this remaining space smaller than current best?
    bc1f next_best_bin          # If not, not a better fit
    
    # Found a better fit
    mov.s $f7, $f6              # Update smallest remaining space
    move $t9, $s2               # Update best bin index
    
next_best_bin:
    addiu $s2, $s2, 1
    j search_best_bin

check_best_bin:
    bgez $t9, add_to_best_bin   # If we found a suitable bin, add to it
    # Else create new bin
    j create_bf_bin

add_to_best_bin:
    mul $s3, $t9, 4             # Calculate offset for best bin
    la $t4, bin_fill
    add $t4, $t4, $s3
    lwc1 $f3, 0($t4)            # Load current fill level of best bin
    add.s $f4, $f3, $f0         # Calculate new fill level
    swc1 $f4, 0($t4)            # Update bin fill level

    la $t6, bin_ptrs
    add $t6, $t6, $s3
    lw $t7, 0($t6)              # Get pointer to bin's memory space

    la $t8, bin_counts
    add $t8, $t8, $s3
    lw $s3, 0($t8)              # Get number of items in this bin
    mul $s4, $s3, 4
    add $s5, $t7, $s4           # Calculate address to store new item
    swc1 $f0, 0($s5)            # Store item in bin
    addi $s3, $s3, 1
    sw $s3, 0($t8)              # Increment bin item count
    j next_bf_item

create_bf_bin:
    li $a0, 40
    li $v0, 9                   # syscall 9 = malloc
    syscall
    move $t7, $v0               # $t7 points to allocated memory (bin)

    mul $s3, $s6, 4
    la $t6, bin_ptrs
    add $t6, $t6, $s3
    sw $t7, 0($t6)              # Save pointer to bin memory

    swc1 $f0, 0($t7)            # Store item in first position of bin
    la $t4, bin_fill
    add $t4, $t4, $s3
    swc1 $f0, 0($t4)            # Set initial fill level
    la $t8, bin_counts
    add $t8, $t8, $s3
    li $s3, 1
    sw $s3, 0($t8)              # Set item count = 1
    addiu $s6, $s6, 1           # Increment bin count

next_bf_item:
    addiu $s0, $s0, 1
    addiu $s1, $s1, 4           # Move to next item
    j bf_loop

# ========== DONE INSERTING ITEMS ==========
bf_done:
    li $s0, 0                   # Reset bin index
# Print and write each bin (same as FF)
print_bf_bins:
    bge $s0, $s6, done_bf_bins

    li $v0, 4
    la $a0, bin_prefix          # Print "Bin "
    syscall
    li $v0, 1
    move $a0, $s0               # Print bin index
    syscall
    li $v0, 4
    la $a0, colon_space         # Print ": "
    syscall

    mul $s1, $s0, 4
    la $t4, bin_ptrs
    add $t4, $t4, $s1
    lw $t5, 0($t4)              # Get pointer to bin
    la $t8, bin_counts
    add $t8, $t8, $s1
    lw $s2, 0($t8)              # Get number of items in bin

    li $s3, 0                   # Reset item index
print_bf_items:
    bge $s3, $s2, end_bf_line
    mul $s4, $s3, 4
    add $s5, $t5, $s4
    lwc1 $f12, 0($s5)           # Load item from bin

    li $v0, 2
    syscall                     # Print float item
    li $v0, 4
    la $a0, comma_space
    syscall

    li $v0, 15
    move $a0, $s7
    move $a1, $s5
    li $a2, 4
    syscall                     # Write float to file (raw binary)

    li $v0, 15
    move $a0, $s7
    la $a1, comma_space
    li $a2, 2
    syscall                     # Write comma to file

    addiu $s3, $s3, 1
    j print_bf_items

end_bf_line:
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 15
    move $a0, $s7
    la $a1, newline
    li $a2, 1
    syscall                     # Write newline to file

    addiu $s0, $s0, 1
    j print_bf_bins

done_bf_bins:
    li $v0, 16
    move $a0, $s7
    syscall                     # Close file
    j menu_loop

quit_program:
    li $v0, 4                   # Syscall 4: print string
    la $a0, thank_you           # Load address of thank you message
    syscall                     # Print "Program closed. Goodbye!"
    li $v0, 10                  # Syscall 10: exit program
    syscall                     # Exit the program


file_error:
    li $v0, 4                   # Syscall 4: print string
    la $a0, msg_no_file         # Load address of file error message
    syscall                     # Print error message: file not found
    li $v0, 10                  # Syscall 10: exit program
    syscall                     # Exit the program


parse_float_csv:
    la $t0, rawdata             # $t0 points to the input string (CSV data)
    la $t1, float_items         # $t1 points to where parsed floats will be stored

# === Start Parsing Loop ===
parse_loop:
    li $t2, 0                   # Initialize integer part of number to 0
    li $t4, 10                  # Constant 10 for base-10 math

# === Parse Integer Part ===
parse_int:
    lb $t3, 0($t0)              # Load current character
    beq $t3, '.', parse_frac    # If '.', switch to parsing fractional part
    beq $t3, ',', store_value   # If ',', end of value — store it
    beqz $t3, end_parse         # If NULL char, end of data

    addi $t3, $t3, -48          # Convert ASCII to digit
    blt $t3, 0, store_value     # Skip if not a digit
    bgt $t3, 9, store_value

    mul $t2, $t2, $t4           # Multiply accumulator by 10
    add $t2, $t2, $t3           # Add digit
    addiu $t0, $t0, 1           # Move to next character
    j parse_int                 # Repeat

# === Parse Fractional Part ===
parse_frac:
    li $t5, 0                   # Initialize fractional value
    li $t6, 0                   # Digit count in fractional part

parse_frac_loop:
    addiu $t0, $t0, 1           # Move to next character
    lb $t3, 0($t0)              # Load character
    beq $t3, ',', store_value   # If ',', end of value
    beqz $t3, store_value       # If NULL, end of data

    addi $t3, $t3, -48          # Convert ASCII to digit
    blt $t3, 0, store_value     # Skip if not digit
    bgt $t3, 9, store_value

    mul $t5, $t5, $t4           # Multiply accumulator by 10
    add $t5, $t5, $t3           # Add digit
    addiu $t6, $t6, 1           # Increase fraction digit count
    j parse_frac_loop           # Repeat

# === Store Final Parsed Float ===
store_value:
    mtc1 $t2, $f1               # Move integer part to float register
    cvt.s.w $f1, $f1            # Convert to single precision float

    beqz $t6, skip_frac         # If no fractional part, skip

    mtc1 $t5, $f2               # Move fractional digits to float
    cvt.s.w $f2, $f2

    li $t8, 1                   # Initialize divisor = 1
    li $t9, 10                  # Base-10

# === Calculate 10^fraction_length for division ===
frac_div:
    beq $t6, 0, done_frac_div
    mul $t8, $t8, $t9
    subi $t6, $t6, 1
    j frac_div

done_frac_div:
    mtc1 $t8, $f3               # Move divisor to float
    cvt.s.w $f3, $f3
    div.s $f2, $f2, $f3         # Divide fractional value by divisor
    add.s $f1, $f1, $f2         # Combine int + frac = full float

# === Save Final Value ===
skip_frac:
    swc1 $f1, 0($t1)            # Store float to float_items array
    addiu $t1, $t1, 4           # Move pointer to next float slot
    li $t2, 0                   # Reset integer part
    li $t5, 0                   # Reset fractional value
    li $t6, 0                   # Reset fraction count
    addiu $t0, $t0, 1           # Move to next character
    j parse_loop                # Continue parsing

# === Parsing Complete ===
end_parse:
    jr $ra                      # Return from function
