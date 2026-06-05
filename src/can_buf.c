#include "can_buf.h"
#include "string.h"
#include <stdio.h>

can_buf_info_t can_buf_info;

void can_buf_init(void)
{
    can_buf_info.frame_num = 0;
}

int can_buf_enqueue(int sof, int id, int fd, int dlc, const unsigned char *data)
{
    int ret;

    if(sof == 1)
    {
        if(can_buf_info.frame_num < CAN_ARBI_FRAME_MAXLEN)
        {
            can_buf_info.frame_buf[can_buf_info.frame_num].sof = sof;
            can_buf_info.frame_buf[can_buf_info.frame_num].id = id;
            can_buf_info.frame_buf[can_buf_info.frame_num].fd = fd;
            can_buf_info.frame_buf[can_buf_info.frame_num].dlc = dlc;
            memcpy(can_buf_info.frame_buf[can_buf_info.frame_num].data, data, strlen(data)+1);

            can_buf_info.frame_num++;
			
			printf("(enqueue) frame number : %d\n", can_buf_info.frame_num);
            ret = 0;
        }
        else
        {
            ret = 1;
        }
    }
    else
    {
        // No CAN Frame
        ret = 0;
    }

    return ret;
}

int can_buf_dequeue(int *sof, int *id, int *fd, int *dlc, unsigned char *data)
{
    int ret;
    can_frame_t tx_can_frame;

    if(can_buf_info.frame_num > 0)
    {
        memcpy(&tx_can_frame, &can_buf_info.frame_buf[0], sizeof(can_frame_t));
        can_buf_info.frame_num--;

        *sof = tx_can_frame.sof;
        *id = tx_can_frame.id;
        *fd = tx_can_frame.fd;
        *dlc = tx_can_frame.dlc;
        memcpy(data, tx_can_frame.data, strlen(tx_can_frame.data)+1);

        for(int i = 0 ; i < can_buf_info.frame_num ; i++)
        {
            memcpy(&can_buf_info.frame_buf[i], &can_buf_info.frame_buf[i+1], sizeof(can_frame_t));
        }
		printf("(dequeue) frame number : %d\n", can_buf_info.frame_num);
        ret = 0;
    }
    else
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *dlc = 0;
        data[0] = 0;

        ret = 1;
    }

    return ret;
}
