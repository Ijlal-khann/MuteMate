# # def second_largest(arr):
# #     # your code
# #     second_largest=arr[0]
# #     first_largest=arr[0]
# #     for i in range(len(arr)):
# #         if arr[i]>first_largest:
# #             second_largest = first_largest
# #             first_largest =arr[i]
# #         if arr[i]>second_largest and arr[i]<first_largest:
# #             second_largest=arr[i]    
# #     return second_largest
# # print(second_largest([1,2,3,3,4]))



# # def longest_unique_substring(s):
# #     char_set = set()
# #     left = 0
# #     max_len = 0

# #     for right in range(len(s)):
# #         # If duplicate found, shrink window
# #         while s[right] in char_set:
# #             char_set.remove(s[left])
# #             left += 1

# #         char_set.add(s[right])
# #         max_len = max(max_len, right - left + 1)

# #     return max_len


# # print(longest_unique_substring("abcabcbb"))  # 3
# # print(longest_unique_substring("bbbbb"))     # 1
# # print(longest_unique_substring("pwwkew"))    # 3



# from collections import Counter

# def top_two_frequent(arr):
#     # Count frequencies
#     freq = Counter(arr)
    
#     # Get top 2 elements
#     top_two = [item for item, count in freq.most_common(2)]
    
#     return top_two

# # ✅ Test
# print(top_two_frequent([4,1,2,2,3,4,4,1]))  # Output: [4, 1]

# def merge_sorted_lists(a, b):
#     # your code here
#     i = 0
#     c=[]
#     while i < len(a):
#         if a[i]<b[i]:
#             c.append(a[i])
#         elif a[i]>b[i]:
#             c.append(b[i])
#         i


def transpose_matrix(matrix):
    rows = len(matrix)
    cols = len(matrix[0])
    transposed = []

    for c in range(cols):
        new_row = []
        for r in range(rows):
            new_row.append(matrix[r][c])
        transposed.append(new_row)

    return transposed

# ✅ Test
print(transpose_matrix([[1,2,3],[4,5,6]]))  # Output: [[1,4],[2,5],[3,6]]
