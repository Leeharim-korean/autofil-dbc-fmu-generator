#ifndef _CAN_BUF_H_
#define _CAN_BUF_H_

#define CAN_FRAME_DATA_MAXLEN 200
#define CAN_ARBI_FRAME_MAXLEN 32

typedef struct
{
    int sof;
    int id;
    int fd;
    int dlc;
    unsigned char data[CAN_FRAME_DATA_MAXLEN];
} can_frame_t;

typedef struct
{
    int frame_num;
    can_frame_t frame_buf[CAN_ARBI_FRAME_MAXLEN];
} can_buf_info_t;

void can_buf_init(void);
int can_buf_enqueue(int sof, int id, int fd, int dlc, const unsigned char *data);
int can_buf_dequeue(int *sof, int *id, int *fd, int *dlc, unsigned char *data);

#endif
