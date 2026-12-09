
interface i2c_if;

  wire  scl;
  wire  sda;

  logic scl_drive_low = 1'b0;
  logic sda_drive_low = 1'b0;

  assign scl = scl_drive_low ? 1'b0 : 1'bz;
  assign sda = sda_drive_low ? 1'b0 : 1'bz;

  pullup (scl);
  pullup (sda);

  // START: SDA falls while SCL is high
  task automatic wait_start();
    forever begin
      @(negedge sda);
      if (scl === 1'b1) return;
    end
  endtask

  // STOP: SDA rises while SCL is high (is_sr = 0)
  // Sr  : SDA falls while SCL is high (is_sr = 1)
  task automatic wait_stop_or_sr(output bit is_sr);
    fork
      begin
        forever begin
          @(posedge sda);
          if (scl === 1'b1) begin
            is_sr = 0;
            break;
          end
        end
      end
      begin
        forever begin
          @(negedge sda);
          if (scl === 1'b1) begin
            is_sr = 1;
            break;
          end
        end
      end
    join_any
    disable fork;
  endtask

endinterface : i2c_if
