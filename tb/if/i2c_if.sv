
interface i2c_if (
    input logic clk,
    input logic rst_n
);

  wire  scl;
  wire  sda;

  logic scl_drive_low = 1'b0;
  logic sda_drive_low = 1'b0;

  assign scl = scl_drive_low ? 1'b0 : 1'bz;
  assign sda = sda_drive_low ? 1'b0 : 1'bz;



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

  // assertions
  logic scl_q, sda_q;  // scl/sda at the previous clock
  logic       in_frame;  // between START and STOP
  logic [3:0] bit_cnt;  // SCL rising edges in the current byte: 1-8 data, 9 ACK
  logic       byte_done;  // at least one full byte since the last START

  wire        scl_rise = !scl_q && scl;
  wire        start_det = scl_q && scl && sda_q && !sda;  // START or repeated START
  wire        stop_det = scl_q && scl && !sda_q && sda;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      scl_q     <= 1'b1;
      sda_q     <= 1'b1;
      in_frame  <= 1'b0;
      bit_cnt   <= '0;
      byte_done <= 1'b0;
    end else begin
      scl_q <= scl;
      sda_q <= sda;
      if (start_det) begin
        in_frame  <= 1'b1;
        bit_cnt   <= '0;
        byte_done <= 1'b0;
      end else if (stop_det) begin
        in_frame <= 1'b0;
      end else if (in_frame && scl_rise) begin
        if (bit_cnt == 9) begin
          bit_cnt   <= 1;
          byte_done <= 1'b1;
        end else bit_cnt <= bit_cnt + 1;
      end
    end
  end

  // pull-ups in tb_top, so the bus is never X or Z
  property p_no_x;
    @(posedge clk) disable iff (!rst_n) !$isunknown(
        {scl, sda}
    );
  endproperty

  // SDA may change while SCL is high only as STOP / repeated START,
  // and only on the first SCL high after a finished byte (never inside data or ACK)
  property p_sda_stable_in_byte;
    @(posedge clk) disable iff (!rst_n) (in_frame && $past(
        scl
    ) && scl && $changed(
        sda
    )) |-> (bit_cnt == 1 && byte_done);
  endproperty

  a_no_x :
  assert property (p_no_x);
  a_sda_stable_in_byte :
  assert property (p_sda_stable_in_byte);

endinterface : i2c_if
