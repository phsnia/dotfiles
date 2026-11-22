---
title: demo.sh

---

# demo.sh



## Functions

|                | Name           |
| -------------- | -------------- |
| | **[sum](Files/demo_8sh.md#function-sum)**()<br>Calculate the sum of two integers.  |


## Functions Documentation

### function sum

```cpp
sum()
```

Calculate the sum of two integers. 

**Parameters**: 

  * **a** First integer. 
  * **b** Second integer.


**Return**: The sum of a and b.

**Note**: Bash function return values are limited to exit status values (0–255). Use stdout to return arbitrary integers. 

Adds two integer arguments and returns the result.




## Source code

```cpp
#!/usr/bin/env bash

##
# @brief Calculate the sum of two integers.
#
# Adds two integer arguments and returns the result.
#
# @param a First integer.
# @param b Second integer.
#
# @return The sum of a and b.
#
# @note Bash function return values are limited to exit status
#       values (0–255). Use stdout to return arbitrary integers.
##
sum() {
    local a=$1
    local b=$2
    local result=$((a + b))

    echo "$result"
}
```


-------------------------------

Updated on 2026-11-19 at 02:37:08 +0700
