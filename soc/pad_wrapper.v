// Peripheral pad wrappers.
// Groups the PAD_DIG_IO / PAD_OSC_IO pad instances for PWM, USI, JTAG,
// MCURST and OSC so the top-level only needs one instance per interface.
// (The 32 GPIO pads are wrapped in gpio_pad_wrapper.v.)

// PWM: 12 channels + fault input.
// Channel ordering matches PAD_PWM_CH[0] .. PAD_PWM_CH[11].
module pwm_pad_wrapper(
    pwm_ioctl_oe_n,
    pwm_ioctl_out,
    pwm_pad_id,
    ioctl_pwm_fault,
    PAD_PWM_CH,
    PAD_PWM_FAULT
);
input   [11:0]  pwm_ioctl_oe_n;
input   [11:0]  pwm_ioctl_out;
output  [11:0]  pwm_pad_id;
output          ioctl_pwm_fault;
inout   [11:0]  PAD_PWM_CH;
inout           PAD_PWM_FAULT;

wire    [11:0]  pwm_ioctl_ie_n;
assign          pwm_ioctl_ie_n = ~pwm_ioctl_oe_n;

genvar i;
generate
    for (i = 0; i < 12; i = i + 1) begin : gen_pwm_pad
        PAD_DIG_IO x_pad_dig_io (
            .ID                     (pwm_pad_id[i]          ),
            .IEN                    (pwm_ioctl_ie_n[i]      ),
            .OD                     (pwm_ioctl_out[i]       ),
            .OEN                    (pwm_ioctl_oe_n[i]      ),
            .PAD                    (PAD_PWM_CH[i]          )
        );
    end
endgenerate

PAD_DIG_IO x_pad_pwm_fault (
    .ID                     (ioctl_pwm_fault),
    .IEN                    (1'b0           ),
    .OD                     (1'b0           ),
    .OEN                    (1'b1           ),
    .PAD                    (PAD_PWM_FAULT  )
);

endmodule

// USI: SCLK/SD0/SD1/NSS, shared port layout for USI0/1/2.
// Bit ordering: [0]=SCLK, [1]=SD0, [2]=SD1, [3]=NSS.
module usi_pad_wrapper(
    usi_ioctl_ie_n,
    usi_ioctl_out,
    usi_ioctl_oe_n,
    ioctl_usi_in,
    PAD_USI
);
input   [3:0]   usi_ioctl_ie_n;
input   [3:0]   usi_ioctl_out;
input   [3:0]   usi_ioctl_oe_n;
output  [3:0]   ioctl_usi_in;
inout   [3:0]   PAD_USI;

genvar i;
generate
    for (i = 0; i < 4; i = i + 1) begin : gen_usi_pad
        PAD_DIG_IO x_pad_dig_io (
            .ID                     (ioctl_usi_in[i]        ),
            .IEN                    (usi_ioctl_ie_n[i]      ),
            .OD                     (usi_ioctl_out[i]       ),
            .OEN                    (usi_ioctl_oe_n[i]      ),
            .PAD                    (PAD_USI[i]             )
        );
    end
endgenerate

endmodule

// JTAG: TMS (bidirectional) + TCLK (input only).
module jtag_pad_wrapper(
    cpu_padmux_jtg_tms_oe,
    cpu_padmux_jtg_tms_o,
    padmux_cpu_jtg_tms_i,
    padmux_cpu_jtg_tclk,
    PAD_JTAG_TMS,
    PAD_JTAG_TCLK
);
input           cpu_padmux_jtg_tms_oe;
input           cpu_padmux_jtg_tms_o;
output          padmux_cpu_jtg_tms_i;
output          padmux_cpu_jtg_tclk;
inout           PAD_JTAG_TMS;
inout           PAD_JTAG_TCLK;

wire            cpu_padmux_jtg_tms_oen;
wire            cpu_padmux_jtg_tms_ien;
assign          cpu_padmux_jtg_tms_oen = ~cpu_padmux_jtg_tms_oe;
assign          cpu_padmux_jtg_tms_ien = cpu_padmux_jtg_tms_oe;

PAD_DIG_IO x_PAD_JTAG_TMS (
    .ID                     (padmux_cpu_jtg_tms_i  ),
    .IEN                    (cpu_padmux_jtg_tms_ien),
    .OD                     (cpu_padmux_jtg_tms_o  ),
    .OEN                    (cpu_padmux_jtg_tms_oen),
    .PAD                    (PAD_JTAG_TMS          )
);

PAD_DIG_IO x_PAD_JTAG_TCLK (
    .ID                     (padmux_cpu_jtg_tclk),
    .IEN                    (1'b0               ),
    .OD                     (1'b0               ),
    .OEN                    (1'b1               ),
    .PAD                    (PAD_JTAG_TCLK      )
);

endmodule

// MCURST: input only.
module mcurst_pad_wrapper(
    pad_mcurst_b,
    PAD_MCURST
);
output          pad_mcurst_b;
inout           PAD_MCURST;

PAD_DIG_IO x_PAD_MCURST (
    .ID                     (pad_mcurst_b),
    .IEN                    (1'b0        ),
    .OD                     (1'b0        ),
    .OEN                    (1'b1        ),
    .PAD                    (PAD_MCURST  )
);

endmodule

// OSC: oscillator pad (EHS/ELS).
module osc_pad_wrapper(
    en,
    xosc_in,
    xosc_out,
    clk
);
input           en;
input           xosc_in;
output          xosc_out;
output          clk;

PAD_OSC_IO x_PAD_OSC (
    .CLK                    (clk     ),
    .EN                     (en      ),
    .XOSC_IN                (xosc_in ),
    .XOSC_OUT               (xosc_out)
);

endmodule
