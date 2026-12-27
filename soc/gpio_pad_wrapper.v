// GPIO pad wrapper.
// Groups the 32 PAD_DIG_IO pad instances for PAD_GPIO_0 .. PAD_GPIO_31 into
// one module so the top-level only needs a single instance.
//
// Port order on PAD_GPIO matches PAD_GPIO_0 (bit 0) .. PAD_GPIO_31 (bit 31).
module gpio_pad_wrapper(
    pad_gpio_ien,
    pad_gpio_oen,
    gpio_ioctl_porta_dr,
    ioctl_gpio_ext_porta,
    PAD_GPIO
);

input   [31:0]  pad_gpio_ien;
input   [31:0]  pad_gpio_oen;
input   [31:0]  gpio_ioctl_porta_dr;
output  [31:0]  ioctl_gpio_ext_porta;
inout   [31:0]  PAD_GPIO;

genvar i;
generate
    for (i = 0; i < 32; i = i + 1) begin : gen_gpio_pad
        PAD_DIG_IO x_pad_dig_io (
            .ID                     (ioctl_gpio_ext_porta[i]),
            .IEN                    (pad_gpio_ien[i]        ),
            .OD                     (gpio_ioctl_porta_dr[i] ),
            .OEN                    (pad_gpio_oen[i]        ),
            .PAD                    (PAD_GPIO[i]            )
        );
    end
endgenerate

endmodule
