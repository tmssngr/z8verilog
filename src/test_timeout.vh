`define TEST_TIMEOUT(limit) initial begin #(limit); $fatal(1, "%m: Test timed out"); end
